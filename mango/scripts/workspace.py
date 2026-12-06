#!/usr/bin/env python3

import json
import subprocess
import sys

GROUP_SIZE = 10
GROUP_COUNT = 3
TOTAL_WORKSPACES = GROUP_SIZE * GROUP_COUNT


def get_active_workspace():
    data = json.loads(
        subprocess.check_output(
            ["mmsg", "get", "all-monitors"],
            text=True
        )
    )

    for monitor in data["monitors"]:
        if monitor["active"]:
            for tag in monitor["active_tags"]:
                if 1 <= tag <= TOTAL_WORKSPACES:
                    return tag

    return 1


def dispatch(action, workspace):
    subprocess.run(
        ["mmsg", "dispatch", f"{action},{workspace},0"],
        check=True
    )


def main():
    action = sys.argv[1]
    value = int(sys.argv[2])

    current = get_active_workspace()

    group = (current - 1) // GROUP_SIZE
    slot = (current - 1) % GROUP_SIZE

    if action in ("view", "move"):
        target = group * GROUP_SIZE + value

    elif action in ("group", "move-group"):
        target = (value - 1) * GROUP_SIZE + slot + 1

    elif action == "cycle-group":
        new_group = (group + value) % GROUP_COUNT
        target = new_group * GROUP_SIZE + slot + 1

    else:
        return

    if not 1 <= target <= TOTAL_WORKSPACES:
        return

    if action in ("move", "move-group"):
        dispatch("tag", target)
        dispatch("view", target)
    else:
        dispatch("view", target)


if __name__ == "__main__":
    main()
