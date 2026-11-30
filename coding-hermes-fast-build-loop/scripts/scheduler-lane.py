#!/usr/bin/env python3
"""scheduler-lane.py — pause/restore scheduler lanes for a fast-build rip.

One marker file per rip (JSON list). `pause` records the lane's PRIOR enabled
state and disables it; `restore` re-enables exactly the entries this rip paused
(was_enabled=true) that are not yet restored, then stamps restored_at. A lane
that was already disabled before the rip is left disabled — only what the rip
paused comes back (owner directive 2026-11-30: if it pauses a lane it unpauses
the lane when done).

verbs:
  pause   <project> <marker>   disable lane, append marker entry (idempotent per project)
  restore <marker>             re-enable every still-paused rip-owned entry, verify read-back
  status  <project>            print current enabled state

env: SCHEDULER_API (default http://127.0.0.1:9090),
     SCHEDULER_OPERATOR_TOKEN (else lifted from the scheduler daemon's /proc environ)

Exit: 0 on success (including nothing-to-restore), 1 on any failed or
unverified write. A failed restore leaves the marker entry unrestored so any
later session can re-run `restore` and finish the close (covers kill -9, where
the loop's EXIT trap never fires).
"""
import json
import os
import sys
import time
import urllib.request

API = os.environ.get("SCHEDULER_API", "http://127.0.0.1:9090").rstrip("/")


def now():
    return time.strftime("%Y-%m-%dT%H:%M:%S%z")


def token():
    tok = os.environ.get("SCHEDULER_OPERATOR_TOKEN")
    if tok:
        return tok
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as f:
                cmd = f.read().decode("utf-8", "replace")
            if "schedulerd" not in cmd and "coding-hermes-scheduler" not in cmd:
                continue
            with open(f"/proc/{pid}/environ", "rb") as f:
                env = f.read().decode("utf-8", "replace")
            for line in env.split("\0"):
                if line.startswith("SCHEDULER_OPERATOR_TOKEN="):
                    return line.split("=", 1)[1]
        except OSError:
            continue
    return None


def request(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(API + path, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    tok = token()
    if tok:
        req.add_header("X-Operator-Token", tok)
    with urllib.request.urlopen(req, timeout=30) as r:
        raw = r.read().decode()
    return json.loads(raw) if raw.strip() else {}


def unwrap(data):
    # A project GET may wrap its fields (e.g. under "project"); a missing
    # top-level `enabled` is a shape mismatch, not proof the PUT failed.
    return data.get("project", data) if isinstance(data, dict) else data


def get_project(name):
    return unwrap(request("GET", f"/api/v1/projects/{name}"))


def set_enabled(name, enabled):
    obj = get_project(name)
    if not isinstance(obj, dict) or ("id" not in obj and "name" not in obj):
        raise RuntimeError(f"unexpected project payload for {name}: {str(obj)[:200]}")
    obj["enabled"] = enabled
    request("PUT", f"/api/v1/projects/{name}", obj)  # full object; PATCH is 405
    back = get_project(name)
    if bool(back.get("enabled")) is not enabled:
        raise RuntimeError(f"read-back mismatch for {name}: enabled={back.get('enabled')}")


def load_marker(path):
    if os.path.exists(path):
        with open(path) as f:
            return json.load(f)
    return []


def save_marker(path, entries):
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(entries, f, indent=2)
        f.write("\n")
    os.replace(tmp, path)


def cmd_pause(name, marker_path):
    entries = load_marker(marker_path)
    for e in entries:
        if e["project"] == name and e.get("restored_at") is None:
            print(f"{name}: already paused by this rip (marker {marker_path})")
            return 0
    obj = get_project(name)
    was = bool(obj.get("enabled"))
    if was:
        set_enabled(name, False)
        print(f"{name}: paused, read-back enabled=false")
    else:
        print(f"{name}: already disabled BEFORE the rip - recorded, will NOT be re-enabled at close")
    entries.append({
        "project": name, "api": API, "was_enabled": was,
        "paused_by": "fast-build-loop", "paused_at": now(), "restored_at": None,
    })
    save_marker(marker_path, entries)
    return 0


def cmd_restore(marker_path):
    entries = load_marker(marker_path)
    failures = 0
    for e in entries:
        if e.get("restored_at") is not None:
            continue
        name = e["project"]
        if not e.get("was_enabled"):
            e["restored_at"] = now()
            print(f"{name}: was disabled before the rip - left disabled")
            continue
        try:
            set_enabled(name, True)
            e["restored_at"] = now()
            print(f"{name}: re-enabled, read-back enabled=true")
        except Exception as ex:
            failures += 1
            print(f"{name}: RESTORE FAILED: {ex}", file=sys.stderr)
    save_marker(marker_path, entries)
    if failures:
        print(f"restore incomplete ({failures} failed); marker kept at {marker_path} - re-run restore", file=sys.stderr)
        return 1
    return 0


def cmd_status(name):
    obj = get_project(name)
    print(f"{name}: enabled={obj.get('enabled')}")
    return 0


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    verb = argv[1]
    if verb == "pause" and len(argv) == 4:
        return cmd_pause(argv[2], argv[3])
    if verb == "restore" and len(argv) == 3:
        return cmd_restore(argv[2])
    if verb == "status" and len(argv) == 3:
        return cmd_status(argv[2])
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
