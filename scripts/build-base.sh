#!/usr/bin/env bash
# Build the pinned LineageOS 16.0 j3xnlte base from source.
# Run directly on Linux or WSL2. On Windows use scripts/build-base.ps1 or
# scripts/build-base.cmd, which runs this script inside WSL2.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MANIFEST="$PROJECT_ROOT/manifest/lineage-16.0-j3xnlte-pinned.xml"
BUILD_ROOT="${BUILD_ROOT:-$HOME/miui-j320fn-build}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 2)}"
MIN_FREE_GB="${MIN_FREE_GB:-250}"
SKIP_SYNC=0
CHECK_ONLY=0
ALLOW_LOW_DISK=0

usage() {
  cat <<'EOF'
Build the pinned LineageOS 16.0 j3xnlte base from source.

Usage:
  bash scripts/build-base.sh [options]

Options:
  --build-root DIR    Build tree, logs, and repo launcher location.
                      Default: $HOME/miui-j320fn-build
  --jobs N            Parallel jobs for repo sync and make. Default: nproc.
  --skip-sync         Reuse an existing synced tree (skip repo init/sync).
  --check-only        Check host prerequisites and exit; no sync or build.
  --allow-low-disk    Continue even when free disk is below MIN_FREE_GB.
  -h, --help          Show this help.

Environment:
  BUILD_ROOT          Same as --build-root.
  JOBS                Same as --jobs.
  MIN_FREE_GB         Disk check minimum in GiB. Default: 250.

Windows: run scripts\build-base.ps1 or scripts\build-base.cmd from Windows.
The wrapper runs this script inside WSL2. Native Windows cannot build Android 9.
Linux/WSL2: run this script directly with bash.
EOF
}

die() {
  echo "ERROR: $*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --build-root)
      [[ $# -ge 2 ]] || die "--build-root needs a directory path"
      BUILD_ROOT="$2"
      shift 2
      ;;
    --build-root=*)
      BUILD_ROOT="${1#*=}"
      shift
      ;;
    --jobs)
      [[ $# -ge 2 ]] || die "--jobs needs a positive number"
      JOBS="$2"
      shift 2
      ;;
    --jobs=*)
      JOBS="${1#*=}"
      shift
      ;;
    --skip-sync)
      SKIP_SYNC=1
      shift
      ;;
    --check-only)
      CHECK_ONLY=1
      shift
      ;;
    --allow-low-disk)
      ALLOW_LOW_DISK=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown option: $1 (use --help)"
      ;;
  esac
done

[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || die "--jobs must be a positive integer"
[[ "$MIN_FREE_GB" =~ ^[0-9]+$ ]] || die "MIN_FREE_GB must be a whole number"
[[ -n "$BUILD_ROOT" ]] || die "Build root cannot be empty"

case "$(uname -s 2>/dev/null || echo unknown)" in
  Linux)
    ;;
  Darwin)
    die "This build script needs Linux or WSL2. Native macOS is not supported."
    ;;
  MINGW*|MSYS*|CYGWIN*)
    die "Native Windows cannot build Android 9. Run scripts/build-base.ps1 on Windows, or run scripts/build-base.sh inside WSL2."
    ;;
  *)
    die "This build script needs Linux or WSL2; found $(uname -s 2>/dev/null || echo unknown)."
    ;;
esac

[[ -f "$MANIFEST" ]] || die "Pinned manifest not found: $MANIFEST"

mkdir -p "$BUILD_ROOT"
BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"
TREE="$BUILD_ROOT/tree"
MANIFEST_REPO="$BUILD_ROOT/manifest-repo"
LOG_DIR="$BUILD_ROOT/logs"
mkdir -p "$LOG_DIR"
STAMP="$(date -u '+%Y%m%d-%H%M%S')"
LOG="$LOG_DIR/build-$STAMP.log"

# Save all output to the build log and to the terminal.
exec > >(tee -a "$LOG") 2>&1

echo "LineageOS 16.0 j3xnlte base build"
echo "date_utc: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo "manifest: $MANIFEST"
echo "build_root: $BUILD_ROOT"
echo "build_tree: $TREE"
echo "log: $LOG"
echo "jobs: $JOBS"
echo

if [[ "$BUILD_ROOT" == /mnt/* ]]; then
  echo "WARNING: build root is on a Windows drive ($BUILD_ROOT)."
  echo "WARNING: Windows drives are slow in WSL2 and can break file permissions. Prefer a Linux path such as \$HOME/miui-j320fn-build."
  echo
fi

echo "== Checking host prerequisites =="
host_errors=0
missing=()
for cmd in git curl python3 make gcc g++ unzip zip bc bison flex gperf rsync lzop pngcrush schedtool xsltproc; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    missing+=("$cmd")
  fi
done
if (( ${#missing[@]} > 0 )); then
  echo "Missing required commands: ${missing[*]}"
  echo "Install the LineageOS 16 build packages before building."
  echo "See docs/build-guide.md section 2 and docs/build-environment-validation-2026-12-28.md."
  host_errors=1
fi
if command -v git >/dev/null 2>&1; then
  echo "git: $(git --version 2>&1 | sed -n '1p' || true)"
else
  echo "git: not found"
fi
if command -v python3 >/dev/null 2>&1; then
  echo "python3: $(python3 --version 2>&1 | sed -n '1p' || true)"
else
  echo "python3: not found"
fi
if command -v python >/dev/null 2>&1; then
  python_version="$(python --version 2>&1)"
  python_xy="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null || echo unknown)"
  echo "python: $python_version"
  if [[ "$python_xy" != "2.7" ]]; then
    echo "ERROR: LineageOS 16 build scripts need Python 2.7 as the 'python' command."
    echo "Found: $python_version. Install python-is-python2 or activate a Python 2.7 virtualenv before building."
    host_errors=1
  fi
else
  echo "ERROR: 'python' not found. LineageOS 16 build scripts need Python 2.7 as the 'python' command."
  echo "Install Python 2.7 and python-is-python2, or activate a Python 2.7 virtualenv."
  host_errors=1
fi
if command -v java >/dev/null 2>&1; then
  echo "system java (optional): $(java -version 2>&1 | sed -n '1p')"
else
  echo "system java: not found (not required; pinned manifest includes prebuilts/jdk/jdk8 and prebuilts/jdk/jdk9)"
fi
if command -v make >/dev/null 2>&1; then
  make_version="$(make --version 2>&1 | sed -n '1p' || true)"
  echo "make: ${make_version:-version unknown}"
  case "$make_version" in
    'GNU Make'*) ;;
    *)
      echo "ERROR: GNU Make is required (the 'make' command is not GNU Make)."
      host_errors=1
      ;;
  esac
else
  echo "make: not found (GNU Make is required)"
fi
if command -v gcc >/dev/null 2>&1; then
  echo "gcc: $(gcc --version 2>&1 | sed -n '1p' || true)"
else
  echo "gcc: not found"
fi
if command -v g++ >/dev/null 2>&1; then
  echo "g++: $(g++ --version 2>&1 | sed -n '1p' || true)"
else
  echo "g++: not found"
fi
if command -v repo >/dev/null 2>&1; then
  echo "repo: $(command -v repo)"
else
  echo "repo: not on PATH; a build run downloads the repo launcher to $BUILD_ROOT/bin/repo"
fi

cores="$(nproc 2>/dev/null || echo 0)"
echo "cpu_cores: $cores"
if (( cores > 0 && cores < 8 )); then
  echo "WARNING: ${cores} CPU cores detected. 8 cores are recommended; the build will be slow."
fi
mem_kb="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)"
mem_gb=$(( ${mem_kb:-0} / 1024 / 1024 ))
echo "ram_gb: $mem_gb"
if (( mem_gb < 16 )); then
  echo "WARNING: ${mem_gb} GiB RAM detected. 16 GB is recommended; 8 GB or less risks Java/Soong out-of-memory errors."
fi

avail_kb="$(df -Pk "$BUILD_ROOT" | awk 'NR==2 {print $4}')"
avail_gb=$(( ${avail_kb:-0} / 1024 / 1024 ))
echo "free_disk_gb: $avail_gb at $BUILD_ROOT (script minimum: $MIN_FREE_GB GB; guide recommends 250 GB)"
if (( avail_gb < MIN_FREE_GB )); then
  if (( ALLOW_LOW_DISK == 1 )); then
    echo "WARNING: continuing with low disk because --allow-low-disk was given."
  else
    echo "ERROR: only ${avail_gb} GB free; ${MIN_FREE_GB} GB is required by this script."
    echo "Use a larger disk, or pass --allow-low-disk to continue anyway. A full build can still fail."
    host_errors=1
  fi
fi
echo

if (( CHECK_ONLY == 1 )); then
  if (( host_errors > 0 )); then
    die "Host prerequisite check failed. --check-only was given, so no sync or build was run."
  fi
  echo "Prerequisite check finished. --check-only was given, so no sync or build was run."
  echo "Log: $LOG"
  exit 0
fi
if (( host_errors > 0 )); then
  echo "Fix the host prerequisite errors above before building."
  die "Host prerequisites are incomplete."
fi

REPO_BIN=""
if command -v repo >/dev/null 2>&1; then
  REPO_BIN="$(command -v repo)"
else
  REPO_BIN="$BUILD_ROOT/bin/repo"
  if [[ ! -x "$REPO_BIN" ]]; then
    echo "== Downloading repo launcher =="
    mkdir -p "$BUILD_ROOT/bin"
    curl -fsSL -m 120 https://storage.googleapis.com/git-repo-downloads/repo -o "$REPO_BIN" || die "Could not download the repo launcher."
    chmod +x "$REPO_BIN"
  fi
fi
repo_version="$("$REPO_BIN" --version 2>&1 | sed -n '/repo launcher version/{p;q;}' || true)"
echo "repo: $REPO_BIN (${repo_version:-version unknown})"
echo

if (( SKIP_SYNC == 1 )); then
  [[ -f "$TREE/build/envsetup.sh" ]] || die "--skip-sync was given, but $TREE/build/envsetup.sh does not exist. Run once without --skip-sync."
  echo "== Skipping repo init and sync (--skip-sync) =="
else
  echo "== Preparing pinned manifest repository =="
  rm -rf "$MANIFEST_REPO"
  mkdir -p "$MANIFEST_REPO/manifest"
  cp "$MANIFEST" "$MANIFEST_REPO/manifest/lineage-16.0-j3xnlte-pinned.xml"
  (
    cd "$MANIFEST_REPO"
    git init -q -b main
    git add .
    git -c user.name='j3xnlte build script' -c user.email='build-script@example.invalid' commit -qm 'pinned manifest for j3xnlte build'
  )

  MANIFEST_URL="$(python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).resolve().as_uri())' "$MANIFEST_REPO")" \
    || die "Could not convert the manifest repository path to a file URL."
  echo "manifest_url: $MANIFEST_URL"

  mkdir -p "$TREE"
  cd "$TREE"
  echo "== repo init =="
  "$REPO_BIN" init -u "$MANIFEST_URL" -b main \
    -m manifest/lineage-16.0-j3xnlte-pinned.xml --no-clone-bundle
  echo "== repo sync (all pinned projects) =="
  "$REPO_BIN" sync -c -j"$JOBS" --force-sync --no-clone-bundle --no-tags
fi
echo

cd "$TREE"
[[ -f build/envsetup.sh ]] || die "build/envsetup.sh is missing in $TREE after sync."

prebuilt_jdks=()
for jdk in jdk9 jdk8; do
  if [[ -x "$TREE/prebuilts/jdk/$jdk/linux-x86/bin/javac" ]]; then
    prebuilt_jdks+=("$jdk")
  fi
done
if (( ${#prebuilt_jdks[@]} > 0 )); then
  echo "prebuilt JDK toolchains: ${prebuilt_jdks[*]} (linux-x86/bin/javac found)"
else
  echo "WARNING: no prebuilt JDK javac found under $TREE/prebuilts/jdk; check the sync."
fi

echo "== Recording effective manifest =="
MANIFEST_SNAPSHOT="$LOG_DIR/manifest-pinned-$STAMP.xml"
if ! "$REPO_BIN" manifest -r -o "$MANIFEST_SNAPSHOT"; then
  echo "WARNING: repo manifest -r failed. Copying the pinned manifest as the snapshot instead."
  cp "$MANIFEST" "$MANIFEST_SNAPSHOT"
fi
echo "manifest snapshot: $MANIFEST_SNAPSHOT"
echo

echo "== Building lineage_j3xnlte-userdebug =="
set +u
# shellcheck disable=SC1091
source build/envsetup.sh
if ! breakfast j3xnlte; then
  set -u
  die "breakfast j3xnlte failed. Check the build log."
fi
if ! mka bacon; then
  set -u
  die "mka bacon failed. Check the build log: $LOG"
fi
set -u

echo
echo "== Build finished =="
shopt -s nullglob
zips=("$TREE"/out/target/product/j3xnlte/lineage-16.0-*.zip)
if (( ${#zips[@]} == 0 )); then
  die "Build finished, but no ROM ZIP matched $TREE/out/target/product/j3xnlte/lineage-16.0-*.zip"
fi

for zip in "${zips[@]}"; do
  zip_dir="$(dirname "$zip")"
  zip_name="$(basename "$zip")"
  (
    cd "$zip_dir"
    sha256sum "$zip_name"
  ) | tee "$zip.sha256"
done

echo
echo "ROM ZIP(s): ${zips[*]}"
echo "SHA-256 file(s) are next to each ROM ZIP."
echo "Build log: $LOG"
echo "Manifest snapshot: $MANIFEST_SNAPSHOT"
echo "Do not commit the ROM ZIP, vendor blobs, or build outputs to Git."
