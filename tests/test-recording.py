#!/usr/bin/env python3

import fcntl
import json
import os
from pathlib import Path
import signal
import select
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "mango/scripts/record.sh"

MOCK_RECORDER = """#!/usr/bin/env python3
import ctypes
import json
from pathlib import Path
import signal
import sys
import time

# Give the fake process the expected Linux process name.
if ctypes.CDLL(None).prctl(15, b"gpu-screen-reco", 0, 0, 0) != 0:
    sys.exit(1)

def stop(*args):
    Path(sys.argv[sys.argv.index("-o") + 1]).write_text("Mock recording")
    sys.exit(0)

signal.signal(signal.SIGINT, stop)
signal.signal(signal.SIGTERM, stop)
print(json.dumps(sys.argv[1:]), flush=True)

# Never leave a fake recorder running indefinitely.
deadline = time.monotonic() + 20
while time.monotonic() < deadline:
    time.sleep(0.05)
sys.exit(1)
"""


class RecordingTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)

        self.bin = self.root / "bin"
        self.runtime = self.root / "runtime"
        self.home = self.root / "home"

        for directory in (self.bin, self.runtime, self.home):
            directory.mkdir()

        self.state = self.runtime / "mango-recording.pid"
        self.log = self.runtime / "mango-recording.log"
        self.recordings = self.home / "Custom Videos" / "Recordings"

        self.env = os.environ.copy()
        self.env.update({
            "PATH": f"{self.bin}:{os.environ['PATH']}",
            "HOME": str(self.home),
            "XDG_RUNTIME_DIR": str(self.runtime),
            "MOCK_MONITORS": json.dumps({"monitors": [
                {"name": "eDP-1", "active": False},
                {"name": "DP-2", "active": True},
            ]}),
        })

        self.mock("gpu-screen-recorder", MOCK_RECORDER)
        self.mock("mmsg", '#!/bin/sh\nprintf "%s\\n" "$MOCK_MONITORS"\n')
        self.mock("notify-send", "#!/bin/sh\nexit 0\n")
        self.mock("xdg-user-dir", '#!/bin/sh\nprintf "%s\\n" "$HOME/Custom Videos"\n')
        self.mock("slurp", '#!/bin/sh\nprintf "800x600+0+0\\n"\n')

    def mock(self, name, content):
        path = self.bin / name
        path.write_text(content)
        path.chmod(0o755)

    def run_script(self, mode="screen"):
        return subprocess.run(
            ["bash", str(SCRIPT), mode], env=self.env,
            capture_output=True, text=True, timeout=6,
        )

    def start_process(self, command, stdout=subprocess.DEVNULL):
        process = subprocess.Popen(
            command, env=self.env, stdout=stdout,
            stderr=subprocess.PIPE, text=True, start_new_session=True,
        )
        self.addCleanup(self.cleanup_process, process)
        return process

    @staticmethod
    def cleanup_process(process):
        if process.poll() is None:
            process.send_signal(signal.SIGINT)
            try:
                process.communicate(timeout=3)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.communicate(timeout=3)
        else:
            if process.stderr:
                process.stderr.close()
            if process.stdout:
                process.stdout.close()

    def start(self, mode="screen", previous_pid=None):
        process = self.start_process(["bash", str(SCRIPT), mode])

        for _ in range(120):
            try:
                values = self.state.read_text().split()
                if len(values) == 2 and values[0] != str(previous_pid):
                    return process
            except FileNotFoundError:
                pass

            if process.poll() is not None:
                break
            time.sleep(0.05)

        self.fail("Recorder did not create valid recording state")

    def finish(self, process):
        _, error = process.communicate(timeout=6)
        self.assertEqual(process.returncode, 0, error)
        self.assertFalse(self.state.exists())
        self.assertTrue(list(self.recordings.glob("*.mp4")))

    def test_screen_toggle(self):
        process = self.start()
        args = json.loads(self.log.read_text())
        self.assertEqual(args[args.index("-w") + 1], "DP-2")
        self.assertNotIn("-a", args)
        self.assertEqual(self.run_script().returncode, 0)
        self.finish(process)

    def test_audio_interrupt(self):
        process = self.start("audio")
        args = json.loads(self.log.read_text())
        self.assertEqual(args[args.index("-a") + 1], "default_output")
        process.send_signal(signal.SIGINT)
        self.finish(process)

    def test_region(self):
        process = self.start("region")
        args = json.loads(self.log.read_text())
        self.assertEqual(args[args.index("-region") + 1], "800x600+0+0")
        self.assertEqual(self.run_script("region").returncode, 0)
        self.finish(process)

    def test_lock(self):
        with (self.runtime / "mango-recording.lock").open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            result = self.run_script()
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("operation is in progress", result.stderr)
            self.assertFalse(self.state.exists())

    def test_stale_and_legacy_state(self):
        other = self.start_process([
            str(self.bin / "gpu-screen-recorder"),
            "-o", str(self.root / "unrelated.mp4"),
        ], stdout=subprocess.PIPE)

        ready, _, _ = select.select([other.stdout], [], [], 3)
        self.assertTrue(ready, "Mock recorder did not start")
        self.assertTrue(other.stdout.readline(), "Mock recorder exited")

        # A legacy PID without start time must not be trusted.
        self.state.write_text(f"{other.pid}\n")
        result = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertIsNone(other.poll())

        # A reused PID with the wrong start time must not be signalled.
        self.state.write_text(f"{other.pid} 1\n")
        process = self.start(previous_pid=other.pid)
        self.assertIsNone(other.poll())
        self.assertEqual(self.run_script().returncode, 0)
        self.finish(process)
        self.assertIsNone(other.poll())

    def test_no_active_monitor(self):
        self.env["MOCK_MONITORS"] = '{"monitors":[]}'
        result = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Could not detect the active monitor", result.stderr)
        self.assertFalse(self.state.exists())

    def test_missing_runtime(self):
        del self.env["XDG_RUNTIME_DIR"]
        result = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Session runtime directory is unavailable", result.stderr)
        self.assertFalse(self.state.exists())


if __name__ == "__main__":
    unittest.main(verbosity=2)