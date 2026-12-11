#!/usr/bin/env python3
"""轮询 GitHub Actions，等本轮提交的构建跑完再退出。

用法：
    python3 Tools/poll_ci.py --sha $(git rev-parse HEAD) --timeout 10800

只读 GitHub API，不改仓库；结果同时写到 /tmp/primuse-ci-poll.json。
"""
from __future__ import annotations

import argparse
import json
import subprocess
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

REPO = "sypw233/primuse"
WATCHED = {"Skeuo UI Verify", "Skeuo Primuse Build", "架构关卡"}


def token() -> str:
    return Path("/home/user/.config/github/token").read_text().strip()


def api(path: str):
    req = urllib.request.Request(
        f"https://api.github.com{path}",
        headers={
            "Authorization": f"token {token()}",
            "Accept": "application/vnd.github+json",
            "User-Agent": "primuse-ci-poll",
        },
    )
    with urllib.request.urlopen(req, timeout=30) as response:
        return json.loads(response.read().decode())


def newest_runs(sha: str) -> dict[str, dict]:
    """本次提交每个工作流最新的一条运行。"""
    runs = api(f"/repos/{REPO}/actions/runs?head_sha={sha}&per_page=50")["workflow_runs"]
    picked: dict[str, dict] = {}
    for run in runs:
        name = run.get("name") or ""
        if name in WATCHED and name not in picked:
            picked[name] = run
    return picked


def job_failures(run_id: int) -> list[str]:
    try:
        jobs = api(f"/repos/{REPO}/actions/runs/{run_id}/jobs")["jobs"]
    except urllib.error.HTTPError:
        return []
    lines: list[str] = []
    for job in jobs:
        if job.get("conclusion") not in {"failure", "cancelled"}:
            continue
        lines.append(f"  - {job['name']}: {job.get('conclusion')}")
        for step in job.get("steps", []):
            if step.get("conclusion") in {"failure", "cancelled"}:
                lines.append(f"    · {step['name']}: {step['conclusion']}")
    return lines


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sha", default=subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip())
    parser.add_argument("--interval", type=int, default=60)
    parser.add_argument("--timeout", type=int, default=10800)
    parser.add_argument("--out", default="/tmp/primuse-ci-poll.json")
    parser.add_argument("--require", default="Skeuo UI Verify,Skeuo Primuse Build",
                        help="逗号分隔的工作流名称，全部完成后退出")
    args = parser.parse_args()
    args.sha = subprocess.check_output(["git", "rev-parse", args.sha], text=True).strip()

    deadline = time.monotonic() + args.timeout
    last_signature = None
    while True:
        runs = newest_runs(args.sha)
        summary = {
            "sha": args.sha,
            "checked_at": datetime.now(timezone.utc).isoformat(),
            "runs": {
                name: {
                    "id": run["id"],
                    "status": run["status"],
                    "conclusion": run.get("conclusion"),
                    "url": run["html_url"],
                    "event": run["event"],
                }
                for name, run in runs.items()
            },
        }
        signature = json.dumps(summary["runs"], sort_keys=True)
        if signature != last_signature:
            print(f"[{summary['checked_at']}] {args.sha[:7]}")
            for name, run in sorted(summary["runs"].items()):
                print(f"  {name}: {run['status']} {run['conclusion'] or ''} {run['url']}")
            last_signature = signature
        Path(args.out).write_text(json.dumps(summary, ensure_ascii=False, indent=2))

        expected = {name.strip() for name in args.require.split(",") if name.strip()}
        if expected.issubset(runs) and all(
            runs[name]["status"] == "completed" for name in expected
        ):
            print("\n全部完成：")
            for name in sorted(expected):
                run = runs[name]
                print(f"  {name}: {run['conclusion']}  {run['html_url']}")
                if run["conclusion"] != "success":
                    for line in job_failures(run["id"]):
                        print(line)
            return 0

        if time.monotonic() >= deadline:
            print("\n轮询超时，最后状态已写入", args.out)
            return 2
        time.sleep(args.interval)


if __name__ == "__main__":
    raise SystemExit(main())
