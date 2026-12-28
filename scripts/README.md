# Build scripts

These scripts build the pinned LineageOS 16.0 `j3xnlte` base for SM-J320FN. They have not completed a full sync or build on the Freebuff VM; see [docs/build-attempt-2026-12-28.md](../docs/build-attempt-2026-12-28.md). The host checks, help output, syntax, and regression tests were checked on Linux. The PowerShell 7 parser and wrapper logic were tested with a fake `wsl.exe` on Linux, but the wrapper was not run on a real Windows/WSL2 machine here. See [docs/build-environment-validation-2026-12-28.md](../docs/build-environment-validation-2026-12-28.md).

| File | Where to run it | Purpose |
| --- | --- | --- |
| `build-base.sh` | Linux or WSL2 | Main build script: checks the host, syncs the pinned manifest, builds, and writes logs and SHA-256 files. |
| `build-base.ps1` | Windows PowerShell | Finds WSL2, converts paths, and runs `build-base.sh` inside WSL2. |
| `build-base.cmd` | Windows Command Prompt | Calls `build-base.ps1` with execution-policy bypass. |

Native Windows cannot build Android 9. On Windows, the scripts use **WSL2** with a Linux distribution such as Ubuntu. Do not use WSL1.

## Before you build

1. Install WSL2 and Ubuntu on Windows, or use a Linux machine. Ubuntu 18.04 or 20.04 x86_64 is the reference environment. On this VM the build cannot run because of disk, RAM, CPU, Python 2.7, and package limits.
2. Use a host with at least **8 CPU cores**, **16 GB RAM**, and **250 GB free disk** (SSD). The script warns about low RAM/cores and stops on low disk unless `--allow-low-disk` is given.
3. Install the LineageOS 16 build packages. LineageOS 16.0 build scripts need **Python 2.7 as `python`** (for example `python-is-python2` or a Python 2 virtualenv); the modern `repo` launcher and verification tools also need `python3`. A system JDK is **not required**: the pinned manifest includes `prebuilts/jdk/jdk8` and `prebuilts/jdk/jdk9`. The script checks for `git`, `curl`, `python3`, Python 2.7 `python`, GNU `make`, `gcc`, `g++`, `unzip`, `zip`, `bc`, `bison`, `flex`, `gperf`, `rsync`, `lzop`, `pngcrush`, `schedtool`, and `xsltproc`, but does not install them. See [docs/build-guide.md](../docs/build-guide.md) section 2 and [docs/build-environment-validation-2026-12-28.md](../docs/build-environment-validation-2026-12-28.md).
4. Keep at least 250 GB free in the build location. By default the build tree is `$HOME/miui-j320fn-build` inside WSL2 or Linux, outside this Git repository.

## Build on WSL2 or Linux

From the repository root:

```bash
# Check the host first. This does not sync or build.
bash scripts/build-base.sh --check-only

# Full sync and build.
bash scripts/build-base.sh
```

## Build on Windows with WSL2

From the repository root in PowerShell:

```powershell
# Check WSL2 and the host, then exit.
powershell -ExecutionPolicy Bypass -File .\scripts\build-base.ps1 -CheckOnly

# Full sync and build.
powershell -ExecutionPolicy Bypass -File .\scripts\build-base.ps1
```

Or from Command Prompt:

```bat
scripts\build-base.cmd -CheckOnly
scripts\build-base.cmd
```

The PowerShell wrapper uses the default WSL distribution. Add `-Distro Ubuntu-22.04` (or your distribution name) to choose one. `-BuildRoot "D:\android-build"` is converted to a WSL path; a Linux path such as `/home/me/miui-build` is passed unchanged. Building on `/mnt/c` or `/mnt/d` is slow and can break file permissions, so a path inside the WSL Linux filesystem is better.

## Options

| WSL2/Linux option | Windows option | Meaning |
| --- | --- | --- |
| `--build-root DIR` | `-BuildRoot DIR` | Build tree, logs, and repo launcher location. Default: `$HOME/miui-j320fn-build`. |
| `--jobs N` | `-Jobs N` | Parallel jobs for `repo sync` and `mka`. Default: `nproc`. |
| `--skip-sync` | `-SkipSync` | Reuse an existing synced tree. |
| `--check-only` | `-CheckOnly` | Check prerequisites and exit. No network, sync, or build. |
| `--allow-low-disk` | `-AllowLowDisk` | Continue even when free disk is below the script minimum (250 GB by default). |
| `--help` | `-Help` | Show help. |
| `MIN_FREE_GB=200` (environment) | not exposed | Change the disk-check minimum. |

## What the build script does

1. Checks that it runs on Linux or WSL2 and that the required commands and Python 2.7 exist. Java is optional because the pinned tree has JDK 8/9 prebuilts.
2. Prints Git, Python, GNU Make, compiler, Java (if present), repo, CPU, and RAM information. Warns when RAM is below 16 GiB or cores are below 8. Reports all host-check problems before failing `--check-only`.
3. Checks free disk at the build root. Stops if it is below `MIN_FREE_GB` unless `--allow-low-disk` is given.
4. Creates a temporary local manifest repository from the working-tree copy of `manifest/lineage-16.0-j3xnlte-pinned.xml`, so the current pinned manifest is used even if it has uncommitted edits.
5. Uses `repo` from `PATH`, or downloads the repo launcher to `$BUILD_ROOT/bin/repo`.
6. Runs `repo init` and `repo sync -c -j"$JOBS" --force-sync --no-clone-bundle --no-tags` for all 718 pinned projects.
7. Checks for the prebuilt JDK toolchain under `prebuilts/jdk/jdk9` or `jdk8` and saves `repo manifest -r` to `$BUILD_ROOT/logs/manifest-pinned-<timestamp>.xml`.
8. Runs `source build/envsetup.sh`, `breakfast j3xnlte`, and `mka bacon`.
9. Finds `out/target/product/j3xnlte/lineage-16.0-*.zip`, writes `SHA256SUMS` next to the ZIP as `<zip>.sha256`, and prints the build log, manifest snapshot, and ZIP paths.

All terminal output is saved to `$BUILD_ROOT/logs/build-<timestamp>.log`.

## Safety and limits

- The script does not flash a phone and does not install system packages.
- Build outputs and vendor blobs stay outside Git. Do not commit the ROM ZIP, `out/`, or `vendor/` blobs.
- The build uses the pinned LineageOS 16.0 tree with the J3 kernel and vendor stack. It does not add MIUI files. MIUI integration is still gated in [TODO.md](../TODO.md).
- A full sync and build need a real machine with enough disk, RAM, CPU, Python 2.7, and LineageOS 16 packages. See [docs/build-guide.md](../docs/build-guide.md) and [docs/build-environment-validation-2026-12-28.md](../docs/build-environment-validation-2026-12-28.md).
- If `--skip-sync` is used, the script trusts the existing tree in `$BUILD_ROOT/tree`. Run once without it after changing the manifest.
