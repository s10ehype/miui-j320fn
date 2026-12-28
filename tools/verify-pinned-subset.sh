#!/usr/bin/env bash
# Verify that a small subset of the pinned LineageOS 16.0 manifest fetches and
# checks out at the exact pinned commits. This is not a build script.
#
# Usage: bash tools/verify-pinned-subset.sh [WORK_DIR]
# The default WORK_DIR is /tmp/miui-j3xnlte-pinned-subset and is recreated.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
manifest="$repo_root/manifest/lineage-16.0-j3xnlte-pinned.xml"
work="${1:-/tmp/miui-j3xnlte-pinned-subset}"

case "$work" in
  ""|"/"|"/tmp"|"/workspace"|"/home")
    echo "Refusing unsafe WORK_DIR: '$work'" >&2
    exit 1
    ;;
esac

# Seven small projects covering all three remotes and both recovered vendor trees.
projects=(
  device/samsung/j3xnlte
  device/samsung/sharkls-common
  vendor/samsung/common
  vendor/sprd
  hardware/samsung
  external/sony/boringssl-compat
  external/avb
)

for cmd in git curl python3 sha256sum du; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
done

# This script deletes WORK_DIR before use. Refuse the repository itself, any
# parent of it, and any directory inside it.
repo_abs="$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$repo_root")"
work_abs="$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$work")"
case "$repo_abs/" in
  "$work_abs"/*)
    echo "Refusing unsafe WORK_DIR (it contains the repository): '$work'" >&2
    exit 1
    ;;
esac
case "$work_abs/" in
  "$repo_abs"/*)
    echo "Refusing unsafe WORK_DIR (it is inside the repository): '$work'" >&2
    exit 1
    ;;
esac
work="$work_abs"

echo "date_utc: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo "manifest: $manifest"
echo "manifest_sha256: $(sha256sum "$manifest" | awk '{print $1}')"
echo "git: $(git --version)"
echo "python: $(python3 --version)"
echo "work_dir: $work"
echo "subset projects (${#projects[@]}): ${projects[*]}"
echo

rm -rf "$work"
mkdir -p "$work/bin" "$work/manifest-repo/manifest"
cp "$manifest" "$work/manifest-repo/manifest/lineage-16.0-j3xnlte-pinned.xml"
(
  cd "$work/manifest-repo"
  git init -q -b main
  git add .
  git -c user.name=verify -c user.email=verify@example.invalid commit -qm 'pinned manifest for subset verification'
)

echo "Downloading repo launcher..."
curl -fsSL -m 60 https://storage.googleapis.com/git-repo-downloads/repo -o "$work/bin/repo"
chmod +x "$work/bin/repo"
export PATH="$work/bin:$PATH"
repo_launcher="$(repo --version 2>&1 | sed -n '/repo launcher version/{p;q;}' || true)"
echo "repo_launcher: ${repo_launcher:-version unknown}"
echo

mkdir -p "$work/tree"
cd "$work/tree"
echo "+ repo init (depth 1)"
repo init -u "file://$work/manifest-repo" -b main \
  -m manifest/lineage-16.0-j3xnlte-pinned.xml \
  --depth=1 --no-clone-bundle
echo
echo "+ repo sync subset"
repo sync -c -j"${JOBS:-2}" --no-clone-bundle --no-tags --force-sync -d "${projects[@]}"
echo

python3 - "$manifest" "$work/tree" "${projects[@]}" <<'PY'
import subprocess
import sys
import xml.etree.ElementTree as ET

manifest, tree, *paths = sys.argv[1:]
projects = {p.attrib["path"]: p.attrib for p in ET.parse(manifest).getroot().findall("project")}
bad = 0
for path in paths:
    want = projects[path]["revision"]
    got = subprocess.check_output(
        ["git", "-C", f"{tree}/{path}", "rev-parse", "HEAD"], text=True
    ).strip()
    subject = subprocess.check_output(
        ["git", "-C", f"{tree}/{path}", "log", "-1", "--format=%ad %s", "--date=short"],
        text=True,
    ).strip()
    status = "OK" if got == want else "MISMATCH"
    if got != want:
        bad += 1
    print(f"{status} {path} {got} | {subject}")
print(f"subset verification: {len(paths) - bad}/{len(paths)} revisions match the pinned manifest")
if bad:
    sys.exit(1)
PY

echo
echo "+ disk use of this subset only"
du -sh "$work/tree" "$work/tree/.repo" "$work/tree/device" "$work/tree/vendor" "$work/tree/hardware" "$work/tree/external"
echo
echo "subset sync OK (no compile was run)"
