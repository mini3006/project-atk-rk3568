#!/usr/bin/env python3
"""Consume successful owner dispatches, never download or execute remote code."""
import datetime as dt
import json
import os
from pathlib import Path
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
API = "https://api.github.com/repos/mini3006/project-atk-rk3568/actions/workflows/470487949/runs?branch=main&event=workflow_dispatch&status=success&per_page=30"
STATE = Path.home() / ".local/state/atk-rk3568"
MODES = {"RK3568 vm-request": "local-image", "RK3568 vm-check": "local-check"}


def accepted(run):
    return (run["repository"]["id"] == 1513940446
            and run["head_repository"]["id"] == 1513940446
            and run["workflow_id"] == 470487949
            and run["event"] == "workflow_dispatch"
            and run["head_branch"] == "main"
            and run["conclusion"] == "success"
            and run["actor"]["id"] == 256933537
            and run["triggering_actor"]["id"] == 256933537
            and run["display_title"] in MODES
            and run["run_attempt"] == 1)


def main():
    STATE.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(API, headers={"User-Agent": "atk-rk3568-local"})
    with urllib.request.urlopen(request, timeout=30) as response:
        runs = json.load(response)["workflow_runs"]
    now = dt.datetime.now(dt.timezone.utc)
    for run in reversed(runs):
        if not accepted(run):
            continue
        created = dt.datetime.fromisoformat(run["created_at"].replace("Z", "+00:00"))
        if now - created > dt.timedelta(hours=24):
            continue
        mode = MODES[run["display_title"]]
        record = STATE / str(int(run["id"]))
        if record.exists():
            continue
        if mode == "local-image":
            project = Path(os.environ["BOARD_HOME"])
            if subprocess.run(["flock", "-n", str(project/"logs/build.lock"), "true"]).returncode:
                print("SDK busy, deferred", record.name)
                continue
        with record.open("x") as log:
            print(mode, run["head_sha"], file=log, flush=True)
            result = subprocess.run(["bash", str(ROOT/"scripts/build.sh"), mode],
                                    stdout=log, stderr=subprocess.STDOUT)
            print("exit", result.returncode, file=log)
        print(record.name, mode, result.returncode)
        result.check_returncode()


if __name__ == "__main__":
    main()
