#!/usr/bin/env python3
"""Run fast, offline repository checks for the miui-j320fn project.

Checks:
  - pinned manifest and local overlay syntax
  - required device/kernel/prebuilt projects in the manifest
  - build script structure and safety configuration
  - SHA-256 records in checksums/SHA256SUMS
  - shell script syntax with bash -n
  - PowerShell syntax when pwsh is available
  - relative links in Markdown documentation
"""

import argparse
import hashlib
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FULL_MANIFEST = ROOT / "manifest" / "lineage-16.0-j3xnlte-pinned.xml"
LOCAL_MANIFEST = ROOT / "manifest" / "local_manifest.xml"
CHECKSUMS = ROOT / "checksums" / "SHA256SUMS"


def fail(message):
    print(f"FAIL: {message}", file=sys.stderr)
    return 1


def check_manifest_syntax():
    verify = ROOT / "tools" / "verify-manifest-revisions.py"
    proc = subprocess.run(
        [sys.executable, str(verify), "--mode", "syntax", "--quiet"],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    if proc.returncode != 0:
        print(proc.stdout.rstrip())
        return fail("manifest syntax check failed")
    print("PASS: manifest syntax")
    return 0


def check_build_configuration():
    errors = 0
    try:
        root = ET.parse(FULL_MANIFEST).getroot()
        overlay = ET.parse(LOCAL_MANIFEST).getroot()
    except (ET.ParseError, OSError) as exc:
        return fail(f"cannot parse manifest: {exc}")

    projects = {p.get("path") or p.get("name"): p for p in root.findall("project")}
    overlay_projects = {p.get("path") or p.get("name"): p for p in overlay.findall("project")}
    required_paths = (
        "device/samsung/j3xnlte",
        "device/samsung/sharkls-common",
        "kernel/samsung/sharkls",
        "vendor/samsung/j3xnlte",
        "vendor/samsung/j3xlte",
        "vendor/samsung/common",
        "vendor/sprd",
        "hardware/samsung",
        "external/sony/boringssl-compat",
        "prebuilts/jdk/jdk8",
        "prebuilts/jdk/jdk9",
        "prebuilts/python/linux-x86/2.7.5",
    )
    for path in required_paths:
        if path not in projects:
            print(f"FAIL: required project missing from full manifest: {path}", file=sys.stderr)
            errors += 1
    for path in overlay_projects:
        if path not in projects:
            print(f"FAIL: overlay path missing from full manifest: {path}", file=sys.stderr)
            errors += 1
        elif projects[path].get("revision") != overlay_projects[path].get("revision"):
            print(f"FAIL: overlay revision differs from full manifest: {path}", file=sys.stderr)
            errors += 1
    if len(projects) != 718:
        print(f"FAIL: expected 718 full manifest projects, found {len(projects)}", file=sys.stderr)
        errors += 1
    if len(overlay_projects) != 9:
        print(f"FAIL: expected 9 overlay projects, found {len(overlay_projects)}", file=sys.stderr)
        errors += 1

    sh = (ROOT / "scripts" / "build-base.sh").read_text(encoding="utf-8")
    sh_required = (
        "set -euo pipefail",
        "manifest/lineage-16.0-j3xnlte-pinned.xml",
        "--build-root",
        "--jobs",
        "--skip-sync",
        "--check-only",
        "--allow-low-disk",
        "repo init",
        "repo sync",
        "breakfast j3xnlte",
        "mka bacon",
        ".sha256",
    )
    for text in sh_required:
        if text not in sh:
            print(f"FAIL: build-base.sh is missing expected config: {text}", file=sys.stderr)
            errors += 1
    if not (ROOT / "scripts" / "build-base.sh").stat().st_mode & 0o111:
        print("FAIL: build-base.sh is not executable", file=sys.stderr)
        errors += 1
    for forbidden in ("fastboot ", "heimdall ", " odin ", "repo sync --all"):
        if forbidden in f" {sh} ":
            print(f"FAIL: build-base.sh contains forbidden operation: {forbidden.strip()}", file=sys.stderr)
            errors += 1

    ps = (ROOT / "scripts" / "build-base.ps1").read_text(encoding="utf-8")
    ps_required = (
        "#Requires -Version 5.1",
        "Windows_NT",
        "wsl.exe",
        "build-base.sh",
        "WSL1",
        "wslpath",
        "-CheckOnly",
        "-SkipSync",
        "-AllowLowDisk",
        "-BuildRoot",
        "-Jobs",
    )
    for text in ps_required:
        if text not in ps:
            print(f"FAIL: build-base.ps1 is missing expected config: {text}", file=sys.stderr)
            errors += 1

    cmd = (ROOT / "scripts" / "build-base.cmd").read_bytes()
    if b"build-base.ps1" not in cmd or b"-ExecutionPolicy Bypass" not in cmd:
        print("FAIL: build-base.cmd does not call build-base.ps1 with ExecutionPolicy Bypass", file=sys.stderr)
        errors += 1
    if b"\r\n" not in cmd:
        print("FAIL: build-base.cmd does not use CRLF line endings", file=sys.stderr)
        errors += 1

    tracked = subprocess.run(
        ["git", "-C", str(ROOT), "ls-files"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
    )
    if tracked.returncode == 0:
        bad_artifacts = [
            line
            for line in tracked.stdout.splitlines()
            if (
                re.search(r"\.(zip|img|apk|jar|so|dex|vdex|odex|oat)$", line, re.I)
                or (
                    line.startswith(("builds/", "vendor/"))
                    and not line.endswith(".gitkeep")
                )
            )
        ]
        for line in bad_artifacts:
            print(f"FAIL: build output or proprietary artifact tracked in Git: {line}", file=sys.stderr)
            errors += 1

    if errors:
        print(f"FAIL: build configuration checks ({errors} error(s))", file=sys.stderr)
        return 1
    print("PASS: build configuration")
    return 0


def check_checksums():
    if not CHECKSUMS.is_file():
        return fail("checksums/SHA256SUMS is missing")
    entries = []
    for line_no, raw in enumerate(CHECKSUMS.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        match = re.match(r"^([0-9a-f]{64})\s{2}(.+)$", line)
        if not match:
            print(f"FAIL: bad SHA256SUMS line {line_no}: {raw}", file=sys.stderr)
            return 1
        digest, rel = match.groups()
        if rel.startswith("/") or ".." in Path(rel).parts:
            print(f"FAIL: unsafe SHA256SUMS path: {rel}", file=sys.stderr)
            return 1
        entries.append((digest, rel))
    if not entries:
        return fail("checksums/SHA256SUMS has no entries")
    errors = 0
    for digest, rel in entries:
        path = ROOT / rel
        if not path.is_file():
            print(f"FAIL: checksummed file is missing: {rel}", file=sys.stderr)
            errors += 1
            continue
        actual = hashlib.sha256(path.read_bytes()).hexdigest()
        if actual != digest:
            print(f"FAIL: SHA-256 mismatch: {rel}", file=sys.stderr)
            errors += 1
    required_entries = (
        "manifest/lineage-16.0-j3xnlte-pinned.xml",
        "manifest/local_manifest.xml",
        "tools/verify-manifest-revisions.py",
        "tools/verify-pinned-subset.sh",
        "scripts/build-base.sh",
        "scripts/build-base.ps1",
        "logs/manifest-verification-2026-12-28.tsv",
        "docs/manifest-verification-2026-12-28.md",
        "docs/build-environment-validation-2026-12-28.md",
        "docs/binder-decision.md",
        "docs/cleanup-2026-12-28.md",
        "docs/donor-audit.md",
        "docs/hardware-test-suite.md",
        "logs/2026-12-28-github-actions.log",
    )
    listed = {rel for _, rel in entries}
    for rel in required_entries:
        if rel not in listed:
            print(f"FAIL: required evidence file is not in SHA256SUMS: {rel}", file=sys.stderr)
            errors += 1
    if errors:
        print(f"FAIL: checksum verification ({errors} error(s))", file=sys.stderr)
        return 1
    print(f"PASS: SHA-256 verification ({len(entries)} files)")
    return 0


def check_shell_syntax():
    scripts = sorted(ROOT.rglob("*.sh"))
    errors = 0
    for script in scripts:
        proc = subprocess.run(
            ["bash", "-n", str(script)],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        if proc.returncode != 0:
            print(f"FAIL: bash -n {script.relative_to(ROOT)}: {proc.stderr.strip()}", file=sys.stderr)
            errors += 1
    if errors:
        return 1
    print(f"PASS: shell syntax ({len(scripts)} file(s))")
    return 0


def check_powershell_syntax(pwsh_path):
    ps1 = ROOT / "scripts" / "build-base.ps1"
    pwsh = pwsh_path or shutil.which("pwsh") or shutil.which("powershell")
    if not pwsh:
        print("SKIP: PowerShell parser not found; skipping build-base.ps1 syntax check")
        return 0
    command = (
        "$tokens=$null; $errors=$null; "
        f"[System.Management.Automation.Language.Parser]::ParseFile('{ps1}', [ref]$tokens, [ref]$errors) | Out-Null; "
        "if ($errors.Count -gt 0) { $errors | ForEach-Object { Write-Error $_.Message }; exit 1 }"
    )
    proc = subprocess.run(
        [pwsh, "-NoLogo", "-NoProfile", "-Command", command],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    if proc.returncode != 0:
        print(proc.stderr.strip() or proc.stdout.strip(), file=sys.stderr)
        return fail("PowerShell syntax check failed")
    print(f"PASS: PowerShell syntax ({Path(pwsh).name})")
    return 0


def check_doc_links():
    markdown_files = sorted(ROOT.rglob("*.md"))
    md_link_re = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)(?:\s+[\"'][^\"']*[\"'])?\)")
    html_link_re = re.compile(r"(?:src|href)\s*=\s*[\"']([^\"']+)[\"']", re.IGNORECASE)
    errors = 0
    link_count = 0
    for md in markdown_files:
        if not md.is_file():
            continue
        lines = md.read_text(encoding="utf-8").splitlines()
        in_fence = False
        for line_no, line in enumerate(lines, 1):
            stripped = line.lstrip()
            if stripped.startswith("```") or stripped.startswith("~~~"):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            clean = re.sub(r"`[^`]*`", "", line)
            targets = md_link_re.findall(clean) + html_link_re.findall(clean)
            for target in targets:
                if target.startswith(("http://", "https://", "mailto:", "#", "tel:", "data:")):
                    continue
                path_part = target.split("#", 1)[0]
                if not path_part or "<" in path_part or ">" in path_part:
                    continue
                link_count += 1
                resolved = (md.parent / path_part).resolve()
                if not resolved.exists():
                    print(
                        f"FAIL: broken relative link in {md.relative_to(ROOT)}:{line_no}: {target}",
                        file=sys.stderr,
                    )
                    errors += 1
    if errors:
        print(f"FAIL: documentation links ({errors} broken)", file=sys.stderr)
        return 1
    print(f"PASS: documentation links ({link_count} relative link(s))")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pwsh", default="", help="path to pwsh or powershell executable")
    args = parser.parse_args()

    checks = [
        check_manifest_syntax,
        check_build_configuration,
        check_checksums,
        check_shell_syntax,
        lambda: check_powershell_syntax(args.pwsh),
        check_doc_links,
    ]
    failed = 0
    for check in checks:
        try:
            result = check()
        except Exception as exc:  # keep reporting other checks
            print(f"FAIL: check raised {type(exc).__name__}: {exc}", file=sys.stderr)
            result = 1
        if result != 0:
            failed += 1
    if failed:
        print(f"FAIL: {failed} check group(s) failed", file=sys.stderr)
        return 1
    print("PASS: all repository checks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
