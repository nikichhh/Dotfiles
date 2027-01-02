# Screen Recording

The recording helper provides hardware-accelerated
screen recording using GPU Screen Recorder.

## Recording Modes

| Mode | Description |
|------|-------------|
| `screen` | Record the active monitor without audio |
| `audio` | Record the active monitor with desktop audio |
| `region` | Record a selected screen region |

## Usage

```bash
bash mango/scripts/record.sh screen
bash mango/scripts/record.sh audio
bash mango/scripts/record.sh region
```

Run the recording command again to stop an existing
recording started by the helper.

When running from a terminal, Ctrl+C also requests
a graceful stop.

## Dependencies

| Package | Purpose |
|---------|---------|
| `gpu-screen-recorder` | Recording backend |
| `mangowm` | Active monitor detection through mmsg |
| `jq` | Monitor information parsing |
| `util-linux` | Process locking through flock |
| `slurp` | Region selection |
| `xdg-user-dirs` | Optional Videos directory detection |
| `libnotify` | Optional desktop notifications |

## Monitor Detection

The active MangoWC monitor is detected automatically.

Monitor names are not hardcoded. When detection fails,
recording is aborted rather than capturing the wrong display.

## Recording Destination

Recordings are saved inside the Recordings subdirectory
of the user's configured XDG Videos directory.

The fallback location is:

```text
~/Videos/Recordings/
```

## Recording Settings

- Resolution: Determined by the selected monitor or region
- Frame rate: 60 FPS
- Codec: H.264
- Container: MP4

Actual recording support depends on the system's hardware,
graphics drivers and available encoders.

## Process Management

The helper tracks the recording process using its PID
and Linux process start time.

Process locking prevents simultaneous start and stop
operations from interfering with one another.

Before upgrading from an older version of the recording
helper, finish any active recordings. Do not mix old and
new versions while a recording is running.

## Troubleshooting

The recording log is available at:

```text
$XDG_RUNTIME_DIR/mango-recording.log
```

## Testing

Run the automated recording tests:

```bash
python3 tests/test-recording.py
```

These tests use simulated recording processes and monitor
information. They do not capture the real screen or modify
the user's desktop configuration.

Real hardware testing is still necessary to verify GPU
encoding, audio capture and multi-monitor behavior.