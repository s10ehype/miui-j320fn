# Build guide

Research checked: **2026-12-28**.

> **No build has been validated by this project.** This guide describes the intended reproducible build and records the gaps that must be closed first. Do not present it as a tested recipe. Do not expect a MIUI ZIP until the milestones in [TODO.md](../TODO.md) are met.
>
> **Build-host check (2026-12-28):** this project's Freebuff VM cannot hold or build the tree. It has 7.8 GiB free on `/workspace`, 8.7 GiB on the root overlay, 3.8 GiB RAM, 2 cores, no Python 2.7, and missing build packages. A 7-project pinned subset synced successfully; no ROM was built. See [build-attempt-2026-12-28.md](build-attempt-2026-12-28.md).
>
> **Manifest verification (2026-12-28):** all 718 full-manifest projects and 9 overlay projects are reachable at their exact pinned commits. See [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md).
>
> **Build-environment validation (2026-12-28):** build scripts and host requirements were checked as far as this VM allows; no full sync or ROM build ran. See [build-environment-validation-2026-12-28.md](build-environment-validation-2026-12-28.md).

## 1. What can be built today

- A MIUI 11 port: **does not exist in this repository**.
- An Android 9 base: third-party binary build exists; a reproducible source build from public trees has **not been validated here**.

The first build goal is therefore a clean LineageOS 16.0 `j3xnlte` base build, not a MIUI build.

## 2. Reference build host

Not validated on this host. For a LineageOS 16 / Android 9 tree from roughly the 2018–2020 era, use a dedicated 64-bit Linux build machine or container.

| Resource | Suggested minimum | Notes |
| --- | --- | --- |
| OS | Ubuntu 18.04 or 20.04 x86_64, or WSL2 with one of these releases | Older AOSP trees often fail on very new toolchains/Python. Use a container if the host is newer. Native Windows and WSL1 cannot build Android 9. |
| CPU | 8 cores | More cores shorten builds. |
| RAM | 16 GB | 8 GB risks Java/Soong OOM. |
| Disk | 250 GB free, SSD | Full source + `out/` is large. |
| JDK | Prebuilt JDK 8/9 included in the pinned source tree | LineageOS 16.0 instructions use OpenJDK 1.9 included in the source download (`prebuilts/jdk/jdk9`); a system JDK is not required. Do not substitute a current system JDK as the build JDK. |
| Python | Python 2.7 as `python`, plus Python 3 (`python3`) | LineageOS 11.0–16.0 build scripts use Python 2; modern `repo` 2.75 and verification tools use Python 3. Use `python-is-python2` or a Python 2.7 virtualenv. |
| Tools | `repo`, `git`, `curl`, GNU make, GCC/G++, DPKG packages from the LineageOS 16 instructions | Required commands checked by the build script: `git curl python3 make gcc g++ unzip zip bc bison flex gperf rsync lzop pngcrush schedtool xsltproc` and Python 2.7 `python`. Follow the LineageOS 16 instructions for libraries and multilib packages. |
| Network | Stable broadband | `repo sync` and donor download are large. |

The `.research-tmp` clone this project used for inspection is not part of the build.

A build was attempted on the project's Freebuff VM on 2026-12-28 and stopped at prerequisite checks. Exact limits and evidence are in [build-attempt-2026-12-28.md](build-attempt-2026-12-28.md).

## 3. Source revision lock (base)

These are the public trees inspected on 2026-12-28. They come from the builder's Gitea and XDA source link.

| Local path | Remote | Branch | Commit |
| --- | --- | --- | --- |
| `device/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_device_samsung_j3xnlte | `lineage-16.0` | `eab7b6a967c9162fe9cbcfd9258194d0c8f96a65` |
| `device/samsung/sharkls-common` | https://git.pawlick.ing/kangenterprises/android_device_samsung_sharkls-common | `lineage-16.0` | `92dbe4b904aaba96d6d699461ed1dd5b37c39fdc` |
| `vendor/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xnlte | `lineage-16.0` | `ad737a03772930d10658c6d8d91220c5be62dc8d` |
| `vendor/samsung/j3xlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xlte | `lineage-16.0` | `fc867562174ba7a7002915642e29ed56c8dd9b88` |
| `kernel/samsung/sharkls` | https://git.pawlick.ing/kangenterprises/android_kernel_samsung_sharkls | `lineage-16.0` | `6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4` |
| `hardware/samsung` | https://github.com/LineageOS/android_hardware_samsung | `lineage-16.0` | `871d3f4777603ff6c33a021fc38c9b2265c54f83` |
| `external/sony/boringssl-compat` | https://github.com/LineageOS/android_external_sony_boringssl-compat | `lineage-16.0` | `a6bd2c1296d9a27db4406805b9e6cc9e06a83229` |
| `vendor/samsung/common` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_common | `lineage-16.0` | `6435ca544200336366d66076318c3ecc37161944` |
| `vendor/sprd` | https://git.pawlick.ing/kangenterprises/android_vendor_sprd | `lineage-16.0` | `26ffdee7c6c5e267d77493ab0c11cfd37355a955` |
| Base platform manifest | https://github.com/LineageOS/android.git | `lineage-16.0` | `0f7ff07226e8cacdaacda59f6bedadf497e85afa` (2026-12-18 snapshot) |

### Dependency resolution (2026-12-28)

`device/samsung/j3xnlte/lineage.dependencies` and `device/samsung/sharkls-common/lineage.dependencies` name `djeman` repositories at revision `lineage-16.0`. On GitHub, `djeman/android_vendor_sprd` is blocked and `djeman/android_vendor_samsung_common` and `djeman/android_kernel_samsung_sharkls` showed only `cm-14.1`. The builder's Gitea hosts all of these trees at `lineage-16.0`, including the two missing vendor/common repositories. The manifests remap the projects to Gitea and pin full commit SHAs.

The prepared manifests are:

- [manifest/lineage-16.0-j3xnlte-pinned.xml](../manifest/lineage-16.0-j3xnlte-pinned.xml): standalone full manifest, 718 projects, every revision a 40-character commit SHA, absolute remote URLs. AOSP projects use commit SHAs peeled from the immutable `refs/tags/android-9.0.0_r46` tag.
- [manifest/local_manifest.xml](../manifest/local_manifest.xml): nine-project overlay for the `lineage-16.0` base manifest, all pinned by SHA.

`repo` 2.75 parsed the full manifest successfully and listed 718 unique project paths. All 702 mutable branch/tag refs were resolved with `git ls-remote`. On 2026-12-28 all **718/718** full-manifest projects and **9/9** overlay projects were verified reachable at their exact pinned commits; see [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md). Also on 2026-12-28 a real `repo sync` of 7 pinned projects (including both recovered vendor trees and all three remotes) succeeded, and all 7 checked-out commits matched the manifest; see [logs/2026-12-28-subset-sync.log](../logs/2026-12-28-subset-sync.log). That test showed Gitea URLs need the `.git` suffix; both manifests use it. **No full `repo sync`, compile, flash, or device test was run.**

`vendor/samsung/common` and `vendor/sprd` contain proprietary/vendor files. The manifest only references their repositories; do not commit the cloned files.

## 4. Pinned build sequence (manifest checked; build not yet run)

This sequence is for the base, not a MIUI build.

### Automated build script (recommended)

Use [scripts/build-base.sh](../scripts/build-base.sh) on Linux or WSL2. It checks the host, syncs the pinned manifest, records `repo manifest -r`, builds `lineage_j3xnlte-userdebug`, and writes a `.sha256` file next to the ROM ZIP. Logs go to `$HOME/miui-j320fn-build/logs/` by default, outside Git.

```bash
bash scripts/build-base.sh --check-only
bash scripts/build-base.sh
```

On Windows, use PowerShell with WSL2. Native Windows cannot build Android 9.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-base.ps1 -CheckOnly
powershell -ExecutionPolicy Bypass -File .\scripts\build-base.ps1
```

`scripts\build-base.cmd` is a Command Prompt wrapper for the same PowerShell script. Options: `--build-root`, `--jobs`, `--skip-sync`, `--check-only`, `--allow-low-disk` (Windows: `-BuildRoot`, `-Jobs`, `-SkipSync`, `-CheckOnly`, `-AllowLowDisk`). See [scripts/README.md](../scripts/README.md) for details, defaults, and WSL2 notes. The script was syntax-checked and its host-check paths were tested on Linux with stubs; the PowerShell wrapper was parsed and logic-tested with a fake `wsl.exe`. A full sync and build were not run here. See [build-environment-validation-2026-12-28.md](build-environment-validation-2026-12-28.md).

### Manual sequence

Use the fully pinned manifest from a local clone of this repository (example uses branch `main`):

```bash
repo init -u file:///path/to/miui11-j320fn-repo -b main \
  -m manifest/lineage-16.0-j3xnlte-pinned.xml
repo sync -c -j"$(nproc)" --force-sync --no-clone-bundle --no-tags

source build/envsetup.sh
breakfast j3xnlte
# or: lunch lineage_j3xnlte-userdebug
mka bacon
```

If this repository is hosted at a URL, replace `file:///path/to/miui11-j320fn-repo` with that URL and `main` with its branch. The `file://` plus `-m` path form was checked with a temporary manifest repository; a full sync and build were not run.

For a local overlay on the LineageOS base manifest instead, use [manifest/local_manifest.xml](../manifest/local_manifest.xml) in `.repo/local_manifests/` and then lock the platform with `repo manifest -r`. See [manifest/README.md](../manifest/README.md).

On this project's Freebuff VM the full sync and build were not run because of the host limits above. To verify a small pinned subset on a machine with network access and Python 3:

```bash
bash tools/verify-pinned-subset.sh
```

The script downloads `repo`, syncs 7 small projects by pinned commit, and checks each checked-out commit. It does not compile.

Expected output path, if the build succeeds:

```text
out/target/product/j3xnlte/lineage-16.0-*.zip
```

Record the exact output name. Do not rename it to a MIUI build.

### Source pinning after a successful sync

The full manifest already locks every project revision. After a successful sync, record the effective state and build checksum:

```bash
repo manifest -r -o manifest-pinned.xml
sha256sum out/target/product/j3xnlte/lineage-16.0-*.zip
```

If `manifest-pinned.xml` differs from the committed full manifest, record why (for example, a changed upstream pin). Commit the checksum to this repository; do **not** commit proprietary blobs or the ROM ZIP. If the manifest contains local paths or credentials, redact them.

## 5. Kernel build notes (inspection only)

The kernel tree built by the device makefile is Linux 3.10.100 with `j3xnlte_lineage_defconfig`. Key facts from source inspection:

- `TARGET_ARCH := arm`; `arm-eabi-4.8` toolchain path.
- `CONFIG_ANDROID_BINDER_IPC_32BIT=y` selects binder protocol 7. The recorded decision targets protocol 8 on the same 32-bit ARM kernel and userspace after the base gate, with known missing ARM 8-byte `get_user()` work; see [binder-decision.md](binder-decision.md).
- `CONFIG_MALI400=m`; WLAN module `sprdwl.ko`.
- Separate DTB image via `dtbToolSprd`, six J3XN LTE revisions.
- `CONFIG_MEMCG` and `CONFIG_NAMESPACES` are not enabled.
- SELinux is enabled; build tree uses `SELINUX_IGNORE_NEVERALLOWS`.

A kernel build has not been run or verified here. Before any binder or SELinux kernel change, keep the stock/base boot image and prove that the base build's kernel builds reproducibly with the documented toolchain.

## 6. Planned MIUI build flow (after gates)

The MIUI product name and makefiles do not exist yet. The planned sequence is:

1. Fork the pinned base trees into `device/`, `vendor/`, and `kernel/` (local forks; proprietary blobs stay out of Git).
2. Implement the binder protocol-8 change to the kernel and product config (or the documented fallback); rebuild and test the base. Gate: base smoke test passes. See [binder-decision.md](binder-decision.md).
3. Import donor MIUI files locally into a staging directory outside Git, run the donor audit, and produce the size/collision/signature reports.
4. Add MIUI framework/product integration in `framework/` and `system/` using reviewed patches and overlays. Keep the product target distinct from the base target, for example `miui_j3xnlte`, once the product makefiles are defined.
5. Build and check image size before flashing. Reject builds whose system image exceeds 2,048 MiB.
6. Produce the TWRP ZIP using the template in `recovery/` after the compatibility gates in [porting-guide.md](porting-guide.md).
7. Record build info, checksums, and test results.

No commands for steps 2–7 are final until they are implemented and tested.

## 7. Validation checklist for any build

- [ ] Every repository has a full commit SHA in the pinned manifest.
- [ ] Build starts from a clean checkout (or `mka clean` equivalent) and the toolchain versions are recorded.
- [ ] `system.img` (or equivalent) is within 2,048 MiB; record size and free space.
- [ ] Donor files are listed with origin and licence status; no donor boot/vbmeta/firmware files are included.
- [ ] J3 vendor blobs are extracted only from the authorised local stock image and are not committed.
- [ ] ZIP device assert accepts only `j3xnlte` / `SM-J320FN`.
- [ ] ZIP does not touch EFS, modem, preloader, or user data without explicit user action.
- [ ] Kernel source offer and third-party notices are included for distributed builds.
- [ ] Test on a backed-up physical phone; fill in [compatibility.md](compatibility.md) with measured results.
- [ ] SHA-256 checksums are published next to the build.

## 8. Documentation to update as the build becomes real

- Replace draft commands with tested commands and exact host image/tool versions.
- The full pinned manifest and local overlay are in [manifest/](../manifest/README.md). Update them if the base moves; record the first successful sync manifest. The 2026-12-28 remote verification is in [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md).
- Record the first working base build SHA-256 and test log.
- Add donor build choice and checksum (not the donor file itself).
- Add the exact MIUI integration patch list and image-size report.
- Update [compatibility.md](compatibility.md) with actual test results only.
