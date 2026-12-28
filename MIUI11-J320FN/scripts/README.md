# Build scripts

These scripts build the pinned LineageOS 16.0 `j3xnlte` base for SM-J320FN. They have not completed a full sync or build on the Freebuff VM; see [docs/build-attempt-2026-12-28.md](../docs/build-attempt-2026-12-28.md). The host checks, help output, and syntax were checked on Linux. The Windows launcher was not run on a Windows machine here.

| File | Where to run it | Purpose |
| --- | --- | --- |
| `build-base.sh` | Linux or WSL2 | Main build script: checks the host, syncs the pinned manifest, builds, and writes logs and SHA-256 files. |
| `build-base.ps1` | Windows PowerShell | Finds WSL2, converts paths, and runs `build-base.sh` inside WSL2. |
| `build-base.cmd` | Windows Command Prompt | Calls `build-base.ps1` with execution-policy bypass. |

Native Windows cannot build Android 9. On Windows, the scripts use **WSL2** with a Linux distribution such as Ubuntu. Do not use WSL1.

## Before you build

1. Install WSL2 and Ubuntu on Windows, or use a Linux machine. On this VM the build cannot run because of disk, RAM, CPU, and JDK limits.
2. Use a host with at least **8 CPU cores**, **16 GB RAM**, and **250 GB free disk** (SSD). The script warns about low RAM and stops on low disk unless `--allow-low-disk` is given.
3. Install the LineageOS 16 build packages and the JDK required by the tree. See [docs/build-guide.md](../docs/build-guide.md) section 2 and the LineageOS 16 build instructions. The script checks for common tools (`git`, `curl`, `python3`, `make`, `gcc`, `g++`, `java`, `javac`, `unzip`, `zip`, `bc`, `bison`, `flex`, `gperf`, `rsync`) but does not install them.
4. Keep at least 250 GB free in the build location. By default the build tree is `$HOME/miui-j320fn-build` inside WSL2 or Linux, outside this Git repository.

## Build on WSL2 or Linux

From the repository root:

```bash
# Check the host first. This does not sync or build.
bash MIUI11-J320FN/scripts/build-base.sh --check-only

# Full sync and build.
bash MIUI11-J320FN/scripts/build-base.sh
```

## Build on Windows with WSL2

From the repository root in PowerShell:

```powershell
# Check WSL2 and the host, then exit.
powershell -ExecutionPolicy Bypass -File .\MIUI11-J320FN\scripts\build-base.ps1 -CheckOnly

# Full sync and build.
powershell -ExecutionPolicy Bypass -File .\MIUI11-J320FN\scripts\build-base.ps1
```

Or from Command Prompt:

```bat
MIUI11-J320FN\scripts\build-base.cmd -CheckOnly
MIUI11-J320FN\scripts\build-base.cmd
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

1. Checks that it runs on Linux or WSL2 and that the required commands exist.
2. Prints the Java, Python, and Git versions. Warns when RAM is below 16 GiB.
3. Checks free disk at the build root. Stops if it is below `MIN_FREE_GB` unless `--allow-low-disk` is given.
4. Creates a temporary local manifest repository from the working-tree copy of `manifest/lineage-16.0-j3xnlte-pinned.xml`, so the current pinned manifest is used even if it has uncommitted edits.
5. Uses `repo` from `PATH`, or downloads the repo launcher to `$BUILD_ROOT/bin/repo`.
6. Runs `repo init` and `repo sync -c -j"$JOBS" --force-sync --no-clone-bundle --no-tags` for all 718 pinned projects.
7. Saves `repo manifest -r` to `$BUILD_ROOT/logs/manifest-pinned-<timestamp>.xml`.
8. Runs `source build/envsetup.sh`, `breakfast j3xnlte`, and `mka bacon`.
9. Finds `out/target/product/j3xnlte/lineage-16.0-*.zip`, writes `SHA256SUMS` next to the ZIP as `<zip>.sha256`, and prints the build log, manifest snapshot, and ZIP paths.

All terminal output is saved to `$BUILD_ROOT/logs/build-<timestamp>.log`.

## Safety and limits

- The script does not flash a phone and does not install system packages.
- Build outputs and vendor blobs stay outside Git. Do not commit the ROM ZIP, `out/`, or `vendor/` blobs.
- The build uses the pinned LineageOS 16.0 tree with the J3 kernel and vendor stack. It does not add MIUI files. MIUI integration is still gated in [TODO.md](../TODO.md).
- A full sync and build need a real machine with enough disk, RAM, CPU, and JDK. See [docs/build-guide.md](../docs/build-guide.md).
- If `--skip-sync` is used, the script trusts the existing tree in `$BUILD_ROOT/tree`. Run once without it after changing the manifest.
