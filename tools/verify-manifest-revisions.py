#!/usr/bin/env python3
"""Validate pinned repo manifests and verify exact commit availability.

Syntax checks are offline. Network checks ask each remote for the exact pinned
commit with a tree-less, depth-1 partial fetch. They do not clone project files.

Examples:
  python3 tools/verify-manifest-revisions.py --mode syntax
  python3 tools/verify-manifest-revisions.py --mode network --jobs 8 \
      --report-json logs/manifest-verification.json \
      --report-tsv logs/manifest-verification.tsv
"""

import argparse
import concurrent.futures
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path

HEX40 = re.compile(r"^[0-9a-f]{40}$")


class ManifestError(Exception):
    pass


def load_manifest(path, fallback_remotes=None, fallback_default_remote=None):
    path = Path(path)
    try:
        root = ET.parse(path).getroot()
    except (ET.ParseError, OSError) as exc:
        raise ManifestError(f"cannot parse {path}: {exc}") from exc
    if root.tag != "manifest":
        raise ManifestError(f"{path}: root element is not <manifest>")
    remotes = dict(fallback_remotes or {})
    for elem in root.findall("remote"):
        name = elem.get("name", "").strip()
        fetch = elem.get("fetch", "").strip()
        if not name or not fetch:
            raise ManifestError(f"{path}: remote needs name and fetch")
        if not re.match(r"^https://[^/\s]+/", fetch + "/"):
            raise ManifestError(f"{path}: remote {name} is not an https fetch URL: {fetch}")
        remotes[name] = fetch.rstrip("/")
    default_elem = root.find("default")
    default_remote = fallback_default_remote
    if default_elem is not None and default_elem.get("remote"):
        default_remote = default_elem.get("remote")
    if default_elem is not None and default_elem.get("revision"):
        raise ManifestError(f"{path}: default revision must not hide a branch ref")
    projects = []
    for index, elem in enumerate(root.findall("project"), 1):
        name = (elem.get("name") or "").strip()
        revision = (elem.get("revision") or "").strip()
        path_value = (elem.get("path") or name).strip()
        remote_name = (elem.get("remote") or default_remote or "").strip()
        if not name or not path_value:
            raise ManifestError(f"{path}: project #{index} needs name and path")
        if not HEX40.match(revision):
            raise ManifestError(
                f"{path}: project {name} revision is not a full 40-char SHA: {revision!r}"
            )
        if remote_name not in remotes:
            raise ManifestError(f"{path}: project {name} uses unknown remote {remote_name!r}")
        if name.startswith("/") or ".." in name.split("/") or ".." in path_value.split("/"):
            raise ManifestError(f"{path}: unsafe project name or path: {name} / {path_value}")
        fetch = remotes[remote_name]
        url = f"{fetch}/{name.lstrip('/')}"
        projects.append(
            {
                "source": path.name,
                "path": path_value,
                "name": name,
                "remote": remote_name,
                "url": url,
                "revision": revision,
                "groups": elem.get("groups") or "",
            }
        )
    return remotes, default_remote, projects


def syntax_checks(full_path, overlay_path):
    default_remote = None
    errors = []
    warnings = []
    full_remotes, default_remote, full_projects = load_manifest(full_path)
    overlay_remotes, overlay_default, overlay_projects = load_manifest(
        overlay_path, fallback_remotes=full_remotes, fallback_default_remote=default_remote
    )

    seen_paths = {}
    for project in full_projects:
        key = project["path"]
        if key in seen_paths:
            errors.append(f"duplicate full-manifest path: {key}")
        seen_paths[key] = project
        if project["remote"] == "gitea" and not project["name"].endswith(".git"):
            warnings.append(
                f"Gitea project lacks .git suffix (known smart-HTTP failure): {project['name']}"
            )

    overlay_by_path = {}
    for project in overlay_projects:
        key = project["path"]
        if key in overlay_by_path:
            errors.append(f"duplicate local-overlay path: {key}")
        overlay_by_path[key] = project
        counterpart = seen_paths.get(key)
        if counterpart is None:
            errors.append(f"local-overlay path is not in the full manifest: {key}")
            continue
        for field in ("name", "url", "revision"):
            if counterpart[field] != project[field]:
                errors.append(
                    f"local-overlay {field} differs from full manifest for {key}: "
                    f"{project[field]} != {counterpart[field]}"
                )
        if project["remote"] == "gitea" and not project["name"].endswith(".git"):
            warnings.append(
                f"Gitea overlay project lacks .git suffix: {project['name']}"
            )

    overlay_matches_full = all(
        seen_paths.get(p["path"], {}).get(field) == p[field]
        for p in overlay_projects
        for field in ("name", "url", "revision")
    ) and not any("local-overlay" in e for e in errors)

    return {
        "full_path": str(full_path),
        "overlay_path": str(overlay_path),
        "full_count": len(full_projects),
        "overlay_count": len(overlay_projects),
        "full_by_remote": dict(Counter(p["remote"] for p in full_projects)),
        "overlay_by_remote": dict(Counter(p["remote"] for p in overlay_projects)),
        "overlay_matches_full": overlay_matches_full,
        "errors": errors,
        "warnings": warnings,
        "full_projects": full_projects,
        "overlay_projects": overlay_projects,
    }


def classify_error(stderr):
    text = stderr.strip()
    low = text.lower()
    if any(
        token in low
        for token in (
            "not our ref",
            "couldn't find remote ref",
            "could not find remote ref",
            "unadvertised object",
            "bad object",
            "invalid revision",
            "no such remote ref",
        )
    ):
        return "commit_unavailable"
    if any(
        token in low
        for token in (
            "repository not found",
            "repository access blocked",
            "does not appear to be a git repository",
            "could not read username",
            "could not read password",
            "authentication failed",
            "access denied",
            "not found",
            "returned error: 401",
            "returned error: 403",
            "returned error: 404",
            "returned error: 410",
            "project not found",
        )
    ):
        return "repo_unavailable"
    if any(token in low for token in ("timed out", "timeout")):
        return "timeout"
    if any(
        token in low
        for token in (
            "could not resolve host",
            "failed to connect",
            "network is unreachable",
            "connection refused",
            "connection reset",
            "rpc failed",
            "tls",
            "ssl",
            "returned error: 500",
            "returned error: 502",
            "returned error: 503",
            "returned error: 504",
            "early eof",
        )
    ):
        return "network_error"
    return "error"


def short_error(stderr):
    lines = [line.strip() for line in stderr.splitlines() if line.strip()]
    if not lines:
        return ""
    text = " | ".join(lines[-3:])
    text = re.sub(r"https?://[^\s'\"<>]+", lambda m: m.group(0).split("@")[-1], text)
    return text[:500]


def fetch_exact_commit(project, timeout, use_filter=True):
    sha = project["revision"]
    url = project["url"]
    env = os.environ.copy()
    env["GIT_TERMINAL_PROMPT"] = "0"
    env["GIT_ASKPASS"] = "true"
    tmpdir = tempfile.mkdtemp(prefix="manifest-verify-")
    start = time.monotonic()
    try:
        init = subprocess.run(
            ["git", "init", "-q", "--bare", tmpdir],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            timeout=15,
            env=env,
        )
        if init.returncode != 0:
            return "error", 1, short_error(init.stderr) or "git init failed", start
        cmd = [
            "git",
            "-C",
            tmpdir,
            "-c",
            "protocol.version=2",
            "fetch",
            "--depth=1",
            "--no-tags",
        ]
        if use_filter:
            cmd.append("--filter=tree:0")
        cmd.extend([url, sha])
        proc = subprocess.Popen(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            env=env,
            start_new_session=True,
        )
        try:
            _, stderr = proc.communicate(timeout=timeout)
            code = proc.returncode
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            proc.communicate()
            return "timeout", 1, f"exact fetch exceeded {timeout}s for {url}", start
        if code != 0:
            status = classify_error(stderr)
            return status, 1, short_error(stderr), start
        exists = subprocess.run(
            ["git", "-C", tmpdir, "cat-file", "-e", f"{sha}^{{commit}}"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
            timeout=10,
            env=env,
        )
        if exists.returncode != 0:
            return "error", 1, "fetch returned success but the commit object is absent", start
        return "ok", 1, "", start
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


def verify_project(project, timeout, retries):
    attempts = 0
    last = None
    while attempts < retries:
        attempts += 1
        status, _, error, start = fetch_exact_commit(project, timeout, use_filter=True)
        if status in ("ok", "repo_unavailable", "commit_unavailable"):
            break
        if status != "ok" and attempts < retries:
            time.sleep(1.5 * attempts)
    elapsed_ms = int((time.monotonic() - start) * 1000)
    result = dict(project)
    result.update(
        {
            "status": status,
            "attempts": attempts,
            "error": error,
            "elapsed_ms": elapsed_ms,
        }
    )
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--manifest",
        default=str(Path(__file__).resolve().parent.parent / "manifest" / "lineage-16.0-j3xnlte-pinned.xml"),
    )
    parser.add_argument(
        "--overlay",
        default=str(Path(__file__).resolve().parent.parent / "manifest" / "local_manifest.xml"),
    )
    parser.add_argument("--mode", choices=("syntax", "network"), default="syntax")
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--timeout", type=int, default=45)
    parser.add_argument("--retries", type=int, default=2)
    parser.add_argument("--limit", type=int, default=0, help="limit network checks (testing only)")
    parser.add_argument("--report-json", default="")
    parser.add_argument("--report-tsv", default="")
    parser.add_argument("--quiet", action="store_true")
    args = parser.parse_args()

    if args.jobs < 1 or args.timeout < 5 or args.retries < 1:
        parser.error("jobs must be >=1, timeout >=5, retries >=1")

    try:
        syntax = syntax_checks(args.manifest, args.overlay)
    except ManifestError as exc:
        print(f"SYNTAX ERROR: {exc}", file=sys.stderr)
        return 2

    print(f"Manifest: {args.manifest}")
    print(f"Overlay:  {args.overlay}")
    print(f"Full projects: {syntax['full_count']} {syntax['full_by_remote']}")
    print(f"Overlay projects: {syntax['overlay_count']} {syntax['overlay_by_remote']}")
    print(f"Overlay matches full manifest: {syntax['overlay_matches_full']}")
    for warning in syntax["warnings"]:
        print(f"WARNING: {warning}", file=sys.stderr)
    for error in syntax["errors"]:
        print(f"SYNTAX ERROR: {error}", file=sys.stderr)

    summary = {
        "manifest": str(args.manifest),
        "overlay": str(args.overlay),
        "mode": args.mode,
        "full_count": syntax["full_count"],
        "overlay_count": syntax["overlay_count"],
        "full_by_remote": syntax["full_by_remote"],
        "overlay_by_remote": syntax["overlay_by_remote"],
        "overlay_matches_full": syntax["overlay_matches_full"],
        "syntax_errors": syntax["errors"],
        "warnings": syntax["warnings"],
        "results": [],
    }

    if syntax["errors"]:
        print(f"FAIL: {len(syntax['errors'])} syntax error(s).", file=sys.stderr)
        if args.report_json:
            Path(args.report_json).write_text(json.dumps(summary, indent=2) + "\n")
        return 1

    if args.mode == "syntax":
        print("PASS: manifest syntax, URL construction, path uniqueness, and SHA pinning are valid.")
        summary["network_status"] = "not_run"
        if args.report_json:
            Path(args.report_json).write_text(json.dumps(summary, indent=2) + "\n")
        return 0

    jobs = []
    for project in syntax["full_projects"]:
        item = dict(project)
        item["kind"] = "full"
        jobs.append(item)
    for project in syntax["overlay_projects"]:
        item = dict(project)
        item["kind"] = "overlay"
        jobs.append(item)
    if args.limit:
        jobs = jobs[: args.limit]

    print(
        f"Checking {len(jobs)} pinned commits by exact fetch "
        f"(jobs={args.jobs}, timeout={args.timeout}s, retries={args.retries})..."
    )
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = {
            pool.submit(verify_project, job, args.timeout, args.retries): job for job in jobs
        }
        for index, future in enumerate(concurrent.futures.as_completed(futures), 1):
            result = future.result()
            results.append(result)
            if not args.quiet and (index % 50 == 0 or index == len(jobs)):
                print(f"  checked {index}/{len(jobs)}", flush=True)

    results.sort(key=lambda item: (item["kind"], item["path"]))
    summary["results"] = results
    summaries = {}
    for kind in ("full", "overlay"):
        subset = [r for r in results if r["kind"] == kind]
        by_remote = {}
        for remote in sorted({r["remote"] for r in subset}):
            remote_subset = [r for r in subset if r["remote"] == remote]
            by_remote[remote] = {
                "total": len(remote_subset),
                "ok": sum(1 for r in remote_subset if r["status"] == "ok"),
                "failed": sum(1 for r in remote_subset if r["status"] != "ok"),
            }
        summaries[kind] = {
            "total": len(subset),
            "ok": sum(1 for r in subset if r["status"] == "ok"),
            "failed": sum(1 for r in subset if r["status"] != "ok"),
            "by_remote": by_remote,
            "failure_statuses": dict(
                Counter(r["status"] for r in subset if r["status"] != "ok")
            ),
        }
    summary["summary"] = summaries
    summary["network_status"] = (
        "pass" if all(r["status"] == "ok" for r in results) else "fail"
    )

    failed = [r for r in results if r["status"] != "ok"]
    for kind in ("full", "overlay"):
        info = summaries[kind]
        print(
            f"{kind}: {info['ok']}/{info['total']} reachable; "
            f"failures={info['failed']} {info['failure_statuses'] or ''}".rstrip()
        )
        for remote, rinfo in info["by_remote"].items():
            print(f"  {remote}: {rinfo['ok']}/{rinfo['total']}")
    if failed:
        print(f"FAIL: {len(failed)} project pin(s) could not be verified:")
        for result in failed:
            print(
                f"  [{result['kind']}] {result['path']} ({result['remote']}): "
                f"{result['status']}: {result['error']}"
            )
    else:
        print("PASS: every checked project URL and pinned commit is reachable.")

    if args.report_json:
        Path(args.report_json).write_text(json.dumps(summary, indent=2) + "\n")
    if args.report_tsv:
        columns = (
            "kind",
            "path",
            "name",
            "remote",
            "url",
            "revision",
            "status",
            "attempts",
            "elapsed_ms",
            "error",
        )
        lines = ["\t".join(columns)]
        for result in results:
            lines.append(
                "\t".join(str(result.get(col, "")).replace("\t", " ").replace("\n", " ") for col in columns)
            )
        Path(args.report_tsv).write_text("\n".join(lines) + "\n")
    return 0 if not failed else 1


if __name__ == "__main__":
    sys.exit(main())
