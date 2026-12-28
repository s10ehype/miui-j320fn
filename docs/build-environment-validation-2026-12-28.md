# Build environment validation — 2026-12-28

## Result

**The build scripts were validated as far as this VM allows. No full sync or ROM build was run.**

> **Follow-up (2026-12-28):** a later cleanup pass fixed the host-check early-exit bug and other script/tool issues, and added a seventh regression test. This report keeps its original captured results. See [cleanup-2026-12-28.md](cleanup-2026-12-28.md).

The scripts start correctly, reject bad options, detect this VM's missing prerequisites, and pass host-check logic when the missing commands are stubbed. The real host still lacks Python 2.7, several LineageOS 16 build packages, disk space, RAM, and CPU cores. The Windows wrapper was parsed with PowerShell 7.7.1 and exercised with a fake `wsl.exe` on Linux; it was not run on a real Windows or WSL2 machine.

## Host inspected

| Item | Observed on this VM |
| --- | --- |
| OS | Ubuntu 24.04.5 LTS, Linux 7.0.0-38-generic x86_64 |
| CPU | 2 cores |
| RAM / swap | 3.8 GiB total, 0 B swap |
| Free disk | 7.8 GiB on `/workspace`; 8.7 GiB on `/` and `/tmp` |
| Git | 2.43.0 |
| Python | Python 3.12.3; no `python` or `python2` command |
| GNU Make | GNU Make 4.3 |
| Compilers | GCC 13.3.0, G++ 13.3.0 |
| Java / JDK | No system `java` or `javac` |
| `repo` | Not on `PATH`; launcher 2.75 tested from `/tmp` |
| Missing commands | `bc`, `bison`, `flex`, `gperf`, `lzop`, `pngcrush`, `schedtool`, `xsltproc`; Python 2.7 |
| Network | GitHub, Gitea, and AOSP endpoints reachable |

This host is much newer than the reference environment (Ubuntu 18.04 or 20.04) and far below the disk, RAM, and CPU guidance in [build-guide.md](build-guide.md).

## Requirement analysis

| Requirement | Finding | Status on this VM |
| --- | --- | --- |
| OS / kernel | LineageOS 16 build instructions target Ubuntu 18.04/20.04 x86_64. Ubuntu 24.04 is unsupported for an old Android 9 tree. WSL2 is supported because it runs a real Linux kernel and filesystem; native Windows and WSL1 are not. | **Unsupported host version**; compile not attempted. |
| Java / JDK | The pinned manifest includes `platform/prebuilts/jdk/jdk8` (`13f5a7554ae77bf3cd959445646ecb485a670d3a`) and `platform/prebuilts/jdk/jdk9` (`766de069c8010c6b03b265a91a9a24e5e1983ffa`); both have `linux-x86/bin` and a `linux-x86` toolchain. LineageOS 16.0 instructions state OpenJDK 1.9 is included in the source download. A system JDK is therefore **not required** by the build script. | No system Java found; not an error. Full tree build still untested. |
| Python | LineageOS 11.0–16.0 instructions require Python 2 (`python-is-python2` or a Python 2 virtualenv) for the build scripts. The manifest also pins `platform/prebuilts/python/linux-x86/2.7.5` (`5bcc5eb23dbb00d5e5dbf75835aa2fb79e8bafa2`), but host build commands still need Python 2.7 as `python`. The modern `repo` launcher 2.75 needs Python 3. | **Missing Python 2.7 as `python`**; script now fails with a clear error. `python3` 3.12 works for `repo` and the verification tools. |
| `repo` tool | Downloaded launcher 2.75 (`sha256 d5a78beb87231cadcab6cf40a4db7ea563db70e67a21c249c99090fed6b448a7`). `repo --version` worked with Python 3.12.3. `repo init` with a local manifest repository and `-m manifest/lineage-16.0-j3xnlte-pinned.xml` succeeded; `repo manifest -o` emitted **718** projects. | **Compatible for init/manifest parsing**; full sync not run. |
| GNU Make | `make --version` reports GNU Make 4.3. The script now checks that `make` is GNU Make. This is newer than the reference hosts; actual Android 9 build compatibility is unknown. | Tool present; compile not attempted. |
| Host compiler | GCC/G++ 13.3.0 present. Build host compilation of old host tools on GCC 13 is untested and likely to need fixes; use the supported older Ubuntu release. | Present but too new to claim support. |
| Disk | Script default gate is 250 GiB free. Host has about 8 GiB free. | **Fail** without `--allow-low-disk`; full build impossible here. |
| RAM and CPU | Guide recommends 8+ cores and 16 GB+ RAM. Host has 2 cores and 3.8 GiB RAM with no swap. | Warnings only; full build impractical. |
| Linux/WSL2 commands | Updated script checks `git curl python3 make gcc g++ unzip zip bc bison flex gperf rsync lzop pngcrush schedtool xsltproc`, Python 2.7, GNU Make, and reports Java, repo, CPU, RAM, and disk. | Missing tools detected exactly. |
| WSL2 wrapper | `build-base.ps1` rejects non-Windows hosts, checks for `wsl.exe`, detects a WSL1 kernel, converts paths with `wslpath`, and forwards `-BuildRoot`, `-Jobs`, `-SkipSync`, `-CheckOnly`, `-AllowLowDisk`, and `-Distro` to `build-base.sh`. `-Jobs -1` is now rejected. | **Logic tested with PowerShell 7.7.1 and a fake `wsl.exe`**; real Windows/WSL2 not available. |
| Windows `.cmd` launcher | `build-base.cmd` is ASCII with CRLF and calls `powershell.exe -NoProfile -ExecutionPolicy Bypass -File build-base.ps1`. | Static check passed; not run on Windows. |

### Script corrections made

The previous script required system `java` and `javac`, only warned when `python` was missing, and did not list several LineageOS 16 host tools. This validation found that:

- LineageOS 16.0 includes a prebuilt JDK 8/9 in the pinned source tree, so a system JDK is not a prerequisite.
- LineageOS 16.0 build scripts require Python 2.7 as `python`, not Python 3.
- GNU Make must be GNU make, and common LineageOS host tools (`lzop`, `pngcrush`, `schedtool`, `xsltproc`) were not checked before.

`scripts/build-base.sh` now reports these requirements and checks them. It also prints CPU cores and RAM, checks for the prebuilt JDK toolchain after sync, and reports all host-check problems before failing `--check-only`. `scripts/build-base.ps1` now rejects negative `-Jobs` values.

### Issues found and fixed during validation

- The first verifier run stopped with `AttributeError: 'str' object has no attribute 'name'` because a manifest path was a string. Fixed by converting the path with `Path(path)` in `tools/verify-manifest-revisions.py`.
- ShellCheck reported SC2337 warnings for `grep -m1`/`grep -q` in a `pipefail` pipeline in `scripts/build-base.sh` and `tools/verify-pinned-subset.sh`. Fixed by using `sed -n` with an early quit instead of `grep` in those pipelines.
- The first regression test expected the text `Not enough free disk space`, but the updated script prints `ERROR: only <n> GB free` and fails after reporting all checks. Fixed the test pattern in `tools/test-build-script.sh`.
- The original Windows wrapper ignored negative `-Jobs` values because its `if ($Jobs -gt 0)` check skipped them. Fixed by rejecting `$Jobs -lt 0`.
- A direct Gitea raw-file HTTP request returned the Gitea HTML page rather than source text. The kernel and device source spot checks were read from the shallow pinned checkouts under `/tmp/binder-research/`, not from that URL response.

## Checks run and results

| Check | Command | Result |
| --- | --- | --- |
| Bash syntax | `bash -n scripts/build-base.sh tools/verify-pinned-subset.sh tools/test-build-script.sh` | **Pass** (exit 0) |
| ShellCheck | `shellcheck -S warning ...` (ShellCheck 0.12.0) | **Pass** (exit 0, no warnings) |
| Real host check-only | `bash scripts/build-base.sh --check-only --build-root /tmp/j3-check` | **Expected fail (exit 1)** — see exact errors below |
| Stub host check-only | Stub Python 2.7 and missing commands; `--check-only --allow-low-disk` | **Pass (exit 0)** — check logic works |
| Python 3 as `python` | Stub `python` reports 3.12 | **Expected fail (exit 1)** — Python 2.7 message shown |
| Bad `--jobs` | `--jobs abc` | **Pass rejection (exit 1)** |
| Unknown option | `--unknown` | **Pass rejection (exit 1)** |
| Build-script regression tests | `bash tools/test-build-script.sh` | **6 passed, 0 failed** |
| Repo launcher | `repo --version`, `repo init`, `repo manifest -o` | **Pass** — launcher 2.75, 718 projects parsed |
| PowerShell parse | PowerShell 7.7.1 `Parser::ParseFile` on `build-base.ps1` | **Pass** |
| PowerShell help | `build-base.ps1 -Help` | **Pass (exit 0)** |
| PowerShell negative Jobs | `build-base.ps1 -Jobs -1` | **Pass rejection (exit 1)** |
| PowerShell non-Windows guard | `build-base.ps1 -CheckOnly` without Windows env | **Pass rejection (exit 1)** |
| PowerShell fake WSL2 path | `build-base.ps1 -CheckOnly -AllowLowDisk` with stub `wsl.exe` | **Pass (exit 0)** |
| PowerShell fake WSL1 rejection | Stub kernel `4.4.0-19041-Microsoft` | **Pass rejection (exit 1)** |
| Full sync/build | — | **Not run** — host limits |

### Exact error output from the real host check

```text
Missing required commands: bc bison flex gperf lzop pngcrush schedtool xsltproc
Install the LineageOS 16 build packages before building.
ERROR: 'python' not found. LineageOS 16 build scripts need Python 2.7 as the 'python' command.
Install Python 2.7 and python-is-python2, or activate a Python 2.7 virtualenv.
system java: not found (not required; pinned manifest includes prebuilts/jdk/jdk8 and prebuilts/jdk/jdk9)
make: GNU Make 4.3
gcc: gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
g++: g++ (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
repo: not on PATH; a build run downloads the repo launcher to /tmp/j3-check/bin/repo
cpu_cores: 2
WARNING: 2 CPU cores detected. 8 cores are recommended; the build will be slow.
ram_gb: 3
WARNING: 3 GiB RAM detected. 16 GB is recommended; 8 GB or less risks Java/Soong out-of-memory errors.
free_disk_gb: 8 at /tmp/j3-check (script minimum: 250 GB; guide recommends 250 GB)
ERROR: only 8 GB free; 250 GB is required by this script.
ERROR: Host prerequisite check failed. --check-only was given, so no sync or build was run.
```

### Stub test note

To test the remaining check-only path on this VM, temporary stubs were placed in `/tmp` for `python` (reporting Python 2.7.18) and the missing commands. With `--allow-low-disk --check-only`, the script exited 0 and did not create a build tree. The stubs are test tools only; they are not part of the repository and do not make this VM a valid build host.

## Windows wrapper limits

The wrapper tests used PowerShell 7.7.1 on Linux with a fake `wsl.exe` that delegates commands and performs `wslpath` passthrough. This checks parameter handling, guards, path forwarding, and WSL1 rejection logic. It does **not** prove:

- that `wsl.exe` behaves the same on a real Windows install;
- that a real WSL2 distribution has the required packages, Python 2.7, disk, RAM, or CPU;
- that `build-base.cmd` works in real Command Prompt;
- that Windows PowerShell 5.1 parses the script. The GitHub Actions workflow includes a `windows-latest` job with the Windows PowerShell parser for that.

## Blockers for the first reproducible base build

1. A 64-bit x86_64 Linux host (or WSL2) with at least 250 GiB free disk, 16 GiB RAM, 8+ cores, and a supported older Ubuntu release (18.04/20.04 or container).
2. Python 2.7 available as `python` plus `python3` for the modern `repo` launcher.
3. LineageOS 16 host packages (`bc`, `bison`, `flex`, `gperf`, `lzop`, `pngcrush`, `schedtool`, `xsltproc`, `gcc-multilib`, `g++-multilib`, `libssl-dev`, `libxml2-utils`, `zlib1g-dev`, and the full package list from the LineageOS wiki).
4. A real Windows + WSL2 test before claiming the Windows launcher is verified there.
5. A full `repo sync`, compile, `repo manifest -r`, and ROM SHA-256. None exists yet.

## Evidence

- [logs/2026-12-28-build-env-validation.log](../logs/2026-12-28-build-env-validation.log) — captured validation output.
- [scripts/build-base.sh](../scripts/build-base.sh), [scripts/build-base.ps1](../scripts/build-base.ps1), [scripts/build-base.cmd](../scripts/build-base.cmd) — scripts inspected and changed.
- [scripts/README.md](../scripts/README.md) — updated usage and requirements.
- [tools/test-build-script.sh](../tools/test-build-script.sh) — offline regression tests for host checks.
- [tools/check-repository.py](../tools/check-repository.py) — build configuration and syntax checks.
- [.github/workflows/repository-checks.yml](../.github/workflows/repository-checks.yml) — automated checks, without ROM compilation.

## Sources

- LineageOS Wiki build instructions: https://wiki.lineageos.org/devices/onix/build/variant1 (Java: LineageOS 16.0–17.1 uses OpenJDK 1.9 included in the source download; Python: LineageOS 11.0–16.0 uses Python 2; package list).
- Pinned manifest entries: `prebuilts/jdk/jdk8`, `prebuilts/jdk/jdk9`, `prebuilts/python/linux-x86/2.7.5`, `external/python/cpython2`, `external/python/cpython3` in [manifest/lineage-16.0-j3xnlte-pinned.xml](../manifest/lineage-16.0-j3xnlte-pinned.xml).
- AOSP Gitiles directory listings for `platform/prebuilts/jdk/jdk8` and `jdk9` at their pinned commits (both contain `linux-x86/bin`).
- `repo` launcher: https://storage.googleapis.com/git-repo-downloads/repo (launcher version 2.75 in this run).
- [build-guide.md](build-guide.md) — reference host and base build sequence.
- [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md) — every pinned project and commit verified reachable.
