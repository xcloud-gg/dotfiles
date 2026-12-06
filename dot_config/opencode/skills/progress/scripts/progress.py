#!/usr/bin/env python3
"""Locked, atomic task-manifest transactions for the progress board."""
import argparse
import fcntl
import json
import math
import os
import re
import sys
import tempfile
import time

STATUSES = {"working", "paused", "finished", "failed"}
ID_RE = re.compile(r"[A-Za-z0-9._-]{1,64}")
MAX_TITLE = 120
MANIFEST_LIMIT = 256 * 1024


def now_ms():
    return int(time.time() * 1000)


def fail(message):
    print(f"progress: {message}", file=sys.stderr)
    raise SystemExit(2)


def finite_nonnegative(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value) and value >= 0


def valid_active_since(value):
    return value is None or (
        isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value) and value > 0
    )


def active_segment(value):
    return (
        isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value) and value > 0
    )


def has_control(text):
    return any(ord(ch) < 32 or 127 <= ord(ch) <= 159 for ch in text)


def validate(data):
    version = data.get("version") if isinstance(data, dict) else None
    if not isinstance(data, dict) or type(version) is not int or version != 1:
        fail("manifest must have version 1")
    tasks = data.get("tasks")
    if not isinstance(tasks, list):
        fail("tasks must be an array")
    ids = set()
    for task in tasks:
        if not isinstance(task, dict):
            fail("task must be an object")
        tid = task.get("id")
        if not isinstance(tid, str) or not ID_RE.fullmatch(tid):
            fail("invalid task id")
        if tid in ids:
            fail("duplicate task id")
        ids.add(tid)
        title = task.get("title")
        if not isinstance(title, str) or not title or len(title) > MAX_TITLE or has_control(title):
            fail("invalid task title")
        status = task.get("status", "working")
        if status not in STATUSES:
            fail("invalid task status")
        total = task.get("total", 0)
        done = task.get("done", 0)
        if not finite_nonnegative(total) or not finite_nonnegative(done) or done > total:
            fail("invalid task counts")
        eta = task.get("etaSeconds")
        if eta is not None and not finite_nonnegative(eta):
            fail("invalid etaSeconds")
        active = task.get("activeMs", 0)
        if not finite_nonnegative(active):
            fail("invalid activeMs")
        since = task.get("activeSince")
        if not valid_active_since(since):
            fail("invalid activeSince")
        sid = task.get("sessionId")
        if sid is not None and (not isinstance(sid, str) or not sid.startswith("ses")):
            fail("invalid sessionId")
        started = task.get("startedAt")
        if started is not None and not finite_nonnegative(started):
            fail("invalid startedAt")
    return data


def transition(task, next_status, now):
    if next_status == task.get("status"):
        return dict(task)
    active = task.get("activeMs", 0)
    since = task.get("activeSince")
    if task.get("status") == "working" and active_segment(since):
        active += max(0, now - since)
    task = dict(task)
    task["activeMs"] = active
    task["activeSince"] = None
    task["status"] = next_status
    if next_status == "working":
        task["activeSince"] = now
        if task.get("startedAt") is None:
            task["startedAt"] = now
    return task


def read_manifest(path):
    if not os.path.exists(path):
        return {"version": 1, "tasks": []}
    try:
        with open(path, "rb") as handle:
            raw = handle.read(MANIFEST_LIMIT + 1)
        if len(raw) > MANIFEST_LIMIT:
            fail("manifest too large")
        data = json.loads(raw.decode("utf-8"))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        fail(f"cannot read manifest: {exc}")
    return validate(data)


def write_manifest(path, data):
    text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    if len(text.encode("utf-8")) > MANIFEST_LIMIT:
        fail("manifest too large")
    directory = os.path.dirname(path) or "."
    fd, tmp = tempfile.mkstemp(dir=directory, prefix=".progress.", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(text)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp, path)
    except Exception:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def transaction(path, mutate):
    directory = os.path.dirname(path) or "."
    os.makedirs(directory, exist_ok=True)
    lock_path = os.path.join(directory, "progress.lock")
    lock = open(lock_path, "a+")
    fcntl.flock(lock, fcntl.LOCK_EX)
    try:
        data = read_manifest(path)
        data = mutate(data)
        validate(data)
        write_manifest(path, data)
    finally:
        fcntl.flock(lock, fcntl.LOCK_UN)
        lock.close()


def find(data, task_id):
    for task in data["tasks"]:
        if task.get("id") == task_id:
            return task
    fail(f"unknown task id: {task_id}")


def cmd_add(args):
    now = now_ms()
    status = args.status or "working"

    def mutate(data):
        if any(task.get("id") == args.id for task in data["tasks"]):
            fail("duplicate task id")
        task = {
            "id": args.id,
            "title": args.title,
            "status": status,
            "total": args.total,
            "done": 0,
            "etaSeconds": args.eta,
            "activeMs": 0,
            "activeSince": now if status == "working" else None,
            "sessionId": args.session,
            "startedAt": now,
        }
        data["tasks"].append(task)
        return data

    transaction(args.file, mutate)
    print(f"progress: added {args.id}")


def cmd_update(args):
    now = now_ms()

    def mutate(data):
        task = find(data, args.id)
        if args.status and task.get("status") in {"finished", "failed"} and args.status != task.get("status"):
            fail("terminal task; use reopen")
        if args.status and args.status != task.get("status"):
            task = transition(task, args.status, now)
        if args.done is not None:
            task["done"] = args.done
        if args.total is not None:
            task["total"] = args.total
        if args.eta is not None:
            task["etaSeconds"] = args.eta
        data["tasks"] = [task if item.get("id") == args.id else item for item in data["tasks"]]
        return data

    transaction(args.file, mutate)
    print(f"progress: updated {args.id}")


def cmd_reopen(args):
    now = now_ms()

    def mutate(data):
        task = find(data, args.id)
        if task.get("status") == "working":
            fail("task is already working")
        task = transition(task, "working", now)
        data["tasks"] = [task if item.get("id") == args.id else item for item in data["tasks"]]
        return data

    transaction(args.file, mutate)
    print(f"progress: reopened {args.id}")


def cmd_clear(args):
    transaction(args.file, lambda data: {"version": 1, "tasks": []})
    print("progress: cleared")


def default_file():
    return os.path.join(os.getcwd(), ".opencode", "progress.json")


def main():
    parser = argparse.ArgumentParser(description="Task manifest transactions for the progress board")
    parser.add_argument("--file", default=default_file(), help="manifest path")
    sub = parser.add_subparsers(dest="command", required=True)

    add = sub.add_parser("add")
    add.add_argument("--id", required=True)
    add.add_argument("--title", required=True)
    add.add_argument("--total", type=int, default=0)
    add.add_argument("--status", choices=sorted(STATUSES), default="working")
    add.add_argument("--eta", type=float, default=None)
    add.add_argument("--session", default=None)

    update = sub.add_parser("update")
    update.add_argument("--id", required=True)
    update.add_argument("--done", type=int)
    update.add_argument("--total", type=int)
    update.add_argument("--status", choices=sorted(STATUSES))
    update.add_argument("--eta", type=float)

    reopen = sub.add_parser("reopen")
    reopen.add_argument("--id", required=True)

    sub.add_parser("clear")

    args = parser.parse_args()
    if args.command == "add":
        cmd_add(args)
    elif args.command == "update":
        cmd_update(args)
    elif args.command == "reopen":
        cmd_reopen(args)
    elif args.command == "clear":
        cmd_clear(args)


if __name__ == "__main__":
    main()
