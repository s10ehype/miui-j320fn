#!/usr/bin/env bash
# Offline regression tests for scripts/build-base.sh host checks.
# These tests do not sync or build Android. They use stubs for missing host
# commands so the check-only paths can be tested on a small machine.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$script_dir/.." && pwd)"
build_script="$root/scripts/build-base.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

stub="$tmp/stub-bin"
mkdir -p "$stub"
cat > "$stub/python" <<'EOF'
#!/bin/sh
if [ "$1" = "-c" ]; then
  echo "2.7"
else
  echo "Python 2.7.18"
fi
EOF
chmod +x "$stub/python"
for cmd in bc bison flex gperf lzop pngcrush schedtool xsltproc; do
  printf '#!/bin/sh\nexit 0\n' > "$stub/$cmd"
  chmod +x "$stub/$cmd"
done

pass=0
fail=0
check() {
  local name="$1" want="$2" got="$3"
  if [ "$want" = "$got" ]; then
    echo "PASS: $name (exit $got)"
    pass=$((pass + 1))
  else
    echo "FAIL: $name (wanted exit $want, got $got)"
    fail=$((fail + 1))
  fi
}

set +e
bash "$build_script" --help > "$tmp/help.out" 2>&1
check "help exits 0" 0 $?
grep -q -- '--check-only' "$tmp/help.out" || { echo "FAIL: help omits --check-only"; fail=$((fail + 1)); }

bash "$build_script" --jobs abc > "$tmp/badjobs.out" 2>&1
check "invalid --jobs exits 1" 1 $?

bash "$build_script" --unknown-option > "$tmp/badopt.out" 2>&1
check "unknown option exits 1" 1 $?

PATH="$stub:$PATH" MIN_FREE_GB=999999 bash "$build_script" --check-only --build-root "$tmp/lowdisk" > "$tmp/lowdisk.out" 2>&1
check "low disk without override exits 1" 1 $?
grep -q 'ERROR: only .* GB free' "$tmp/lowdisk.out" || { echo "FAIL: low-disk message missing"; fail=$((fail + 1)); }

PATH="$stub:$PATH" bash "$build_script" --check-only --allow-low-disk --build-root "$tmp/ok" > "$tmp/ok.out" 2>&1
check "stub host check-only exits 0" 0 $?
grep -q 'Prerequisite check finished' "$tmp/ok.out" || { echo "FAIL: check-only completion message missing"; fail=$((fail + 1)); }
[ ! -d "$tmp/ok/tree" ] || { echo "FAIL: check-only created a build tree"; fail=$((fail + 1)); }

mkdir -p "$tmp/python3bin"
cat > "$tmp/python3bin/python" <<'EOF'
#!/bin/sh
if [ "$1" = "-c" ]; then
  echo "3.12"
else
  echo "Python 3.12.3"
fi
EOF
chmod +x "$tmp/python3bin/python"
PATH="$tmp/python3bin:$stub:$PATH" bash "$build_script" --check-only --allow-low-disk --build-root "$tmp/badpy" > "$tmp/badpy.out" 2>&1
check "python 3 as python exits 1" 1 $?
grep -q 'Python 2.7' "$tmp/badpy.out" || { echo "FAIL: Python 2.7 message missing"; fail=$((fail + 1)); }

# Regression: missing git/python3/make/gcc/g++ must not stop the host report early.
limited="$tmp/limited-bin"
mkdir -p "$limited"
for cmd in dirname mkdir date tee uname nproc awk df sed; do
  ln -s "$(command -v "$cmd")" "$limited/$cmd"
done
PATH="$limited" "$BASH" "$build_script" --check-only --allow-low-disk --build-root "$tmp/missing" > "$tmp/missing.out" 2>&1
check "missing core tools report errors and exit 1" 1 $?
grep -q '^Missing required commands: git curl python3 make gcc g++' "$tmp/missing.out" || { echo "FAIL: missing-command list incomplete"; fail=$((fail + 1)); }
for expected in 'git: not found' 'python3: not found' 'make: not found' 'gcc: not found' 'g++: not found'; do
  grep -qF "$expected" "$tmp/missing.out" || { echo "FAIL: missing '$expected' output"; fail=$((fail + 1)); }
done
grep -q 'Host prerequisite check failed' "$tmp/missing.out" || { echo "FAIL: host prerequisite failure summary missing"; fail=$((fail + 1)); }

set -e
echo "build-script tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
