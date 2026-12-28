# Android 9 base investigation

Research checked: **2026-12-28**.

## 1. Short answer

**Android 9 can realistically run on the SM-J320FN, because an unofficial LineageOS 16.0 build for `j3xnlte` already exists and is reported to boot on hardware.** That is a third-party report, not this project's test. It is strong evidence that the J3 hardware can work at API 28 with the 3.10.100 kernel and legacy HALs.

**However, that base is not yet a MIUI 11 base.** It uses binder **protocol 7** (32-bit wire fields). Redmi 6A MIUI 11 uses a 32-bit ARM kernel and apps but binder **protocol 8** (64-bit-wide wire fields, sometimes called "64-bit binder"). Before MIUI integration, the project must implement protocol 8 on the J3 kernel and userspace or use the documented fallback. See [binder-decision.md](binder-decision.md).

## 2. Published Android 9 build

XDA thread (published 2026-12-21):

- Title: "[ROM][UNOFFICIAL][STABLE] LineageOS 16.0 for the Samsung Galaxy J3 (2016) [SM-J320F][SM-J320FN]"
- URL: https://xdaforums.com/t/rom-unofficial-stable-lineageos-16-0-for-the-samsung-galaxy-j3-2016-sm-j320f-sm-j320fn.4813959/
- Download inspected: https://pixeldrain.com/u/X4o3xc2u (the thread contains more than one revision; this is the artifact whose metadata was checked below).

### Author-reported status (not our test)

| Item | Author's statement |
| --- | --- |
| Working | Boots, display, audio, cameras, RIL, Wi-Fi |
| Everything else | "Everything else not mentioned in Not working" (too broad to treat as tested) |
| Known issue | Wi-Fi may randomly drop for a few seconds |
| Not working | GPS; LiveDisplay; NFC on J320FN |
| Installation | Enable OEM unlock; flash TWRP; wipe System, Data, Cache, Dalvik; flash ROM; GApps and Magisk optional |

Other users in the same thread report that the FM tuner finds stations but no audio reaches the speaker or headset on `j3xnlte`. That is a user report, not a maintainer test.

## 3. Artifact metadata checked directly

This project used HTTP range requests on 2026-12-28 to read the ZIP directory, OTA metadata, `system/build.prop`, and system transfer list. The full ZIP was not downloaded or flashed.

| Property | Observed value |
| --- | --- |
| ZIP size | 446,448,623 bytes |
| Package metadata `pre-device` | `j3xnlte,j3xnltexx,j2xlte,j2xltedd,j3xlte` (note: broader than just SM-J320FN) |
| Build ID | `PQ3A.190801.002` |
| Display ID | `lineage_j3xnlte-userdebug 9 PQ3A.190801.002 eng.paw.20261221.153706 test-keys` |
| Android release / SDK | 9 / 28 |
| Security patch | 2022-01-05 |
| Build type / keys | userdebug / test-keys |
| Model / device | `SM-J320FN` / `j3xnlte` |
| CPU ABI | `ro.product.cpu.abilist=armeabi-v7a,armeabi`; `abilist64` is empty |
| Density | `ro.sf.lcd_density=320` |
| Chip / hardware | `ro.chipname=SC9830I`; `ro.product.hardware=SS_SHARKLS` |
| HWUI renderer | `debug.hwui.renderer=opengl` (comment says legacy HWUI OpenGL is lighter for Mali-400) |
| System image | 243,186 blocks span = 949.9 MiB; 240,096 `new` blocks = **937.9 MiB of system data** |
| Boot image entry | 10,444,816 bytes uncompressed in the ROM ZIP |
| ROM ZIP entries | 11 top-level entries, including `boot.img`, `system.new.dat.br`, `system.transfer.list`, `system/build.prop` |

A test-keys userdebug build is normal for an unofficial development port. It is not suitable as a final release without a key and release-variant decision.

## 4. Source repositories and revisions

XDA points to the builder's Gitea: https://git.pawlick.ing/kangenterprises/

This project cloned the public trees and inspected their files and latest commits on 2026-12-28. A GitHub mirror also exists at https://github.com/lineage-j3xnlte but is not complete for the 16.0 device tree.

| Tree | URL | Branch | Commit inspected | Role |
| --- | --- | --- | --- | --- |
| `device/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_device_samsung_j3xnlte | `lineage-16.0` | `eab7b6a967c9162fe9cbcfd9258194d0c8f96a65` | Device product, NFC, manifest, patches |
| `device/samsung/sharkls-common` | https://git.pawlick.ing/kangenterprises/android_device_samsung_sharkls-common | `lineage-16.0` | `92dbe4b904aaba96d6d699461ed1dd5b37c39fdc` | Board config, HAL packages, sepolicy, init, shims |
| `vendor/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xnlte | `lineage-16.0` | `ad737a03772930d10658c6d8d91220c5be62dc8d` | Device proprietary files, generated makefile |
| `vendor/samsung/j3xlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xlte | `lineage-16.0` | `fc867562174ba7a7002915642e29ed56c8dd9b88` | Shared J3 proprietary files |
| `vendor/samsung/common` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_common | `lineage-16.0` | `6435ca544200336366d66076318c3ecc37161944` | Shared Samsung vendor files, STLport, strongSwan |
| `vendor/sprd` | https://git.pawlick.ing/kangenterprises/android_vendor_sprd | `lineage-16.0` | `26ffdee7c6c5e267d77493ab0c11cfd37355a955` | Spreadtrum HAL/module sources and proprietaries makefile |
| `kernel/samsung/sharkls` | https://git.pawlick.ing/kangenterprises/android_kernel_samsung_sharkls | `lineage-16.0` | `6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4` | Linux 3.10.100 kernel and defconfig |
| `hardware/samsung` | https://github.com/LineageOS/android_hardware_samsung | `lineage-16.0` | `871d3f4777603ff6c33a021fc38c9b2265c54f83` | Required by `sharkls-common/lineage.dependencies` |
| `external/sony/boringssl-compat` | https://github.com/LineageOS/android_external_sony_boringssl-compat | `lineage-16.0` | `a6bd2c1296d9a27db4406805b9e6cc9e06a83229` | Required by `sharkls-common/lineage.dependencies` |
| `LineageOS/android` platform snapshot | https://github.com/LineageOS/android | `lineage-16.0` | `0f7ff07226e8cacdaacda59f6bedadf497e85afa` (2026-12-18) | Base manifest; full standalone pin is in `manifest/` |
| `bootable/recovery` / TWRP | https://github.com/NotNoelChannel/twrp_device_samsung_j3xnlte | TWRP tree | Not part of the base build manifest | Recovery |
| Mirrored common trees | https://github.com/lineage-j3xnlte/android_device_samsung_scx35-common and `android_device_samsung_sprd-common` | `lineage-16.0` | Not used by this manifest | Earlier/common SPRD trees; not the ones named by the device tree |

**Dependency resolution (2026-12-28).** The dependency files name `djeman/android_vendor_samsung_common`, `djeman/android_vendor_sprd`, and `djeman/android_kernel_samsung_sharkls` at `lineage-16.0`. On GitHub those branches are missing or blocked (vendor SPRD is blocked; the other two showed only `cm-14.1`). The builder's Gitea organisation hosts all of them, including `android_vendor_samsung_common` (`6435ca544200336366d66076318c3ecc37161944`) and `android_vendor_sprd` (`26ffdee7c6c5e267d77493ab0c11cfd37355a955`). The manifests remap these projects to Gitea and pin full commit SHAs. `hardware/samsung` and `external/sony/boringssl-compat` are pinned too.

The two prepared files are [manifest/lineage-16.0-j3xnlte-pinned.xml](../manifest/lineage-16.0-j3xnlte-pinned.xml) (718 projects, every revision a full commit SHA) and [manifest/local_manifest.xml](../manifest/local_manifest.xml) (nine-project overlay). `repo` 2.75 parsed the full manifest successfully; every mutable ref was resolved with `git ls-remote`. A 7-project subset synced successfully and all 7 commits matched the manifest; no full sync or build was run. See [manifest/README.md](../manifest/README.md) and [build-attempt-2026-12-28.md](build-attempt-2026-12-28.md) for details. This closes the source-revision gap, but **the base build is still not reproduced**.

## 5. Kernel and platform configuration

From the pinned `j3xnlte_lineage_defconfig` and `BoardConfigCommon.mk`:

| Area | Configuration |
| --- | --- |
| Kernel version | Linux **3.10.100** (`VERSION=3`, `PATCHLEVEL=10`, `SUBLEVEL=100`) |
| Architecture | 32-bit ARM, `TARGET_ARCH := arm`, `armv7-a-neon`, `cortex-a7` |
| Platform | `TARGET_BOARD_PLATFORM := sc8830`, bootloader board name `SC9830I` |
| Board config | `j3xnlte_lineage_defconfig` |
| Binder | `CONFIG_ANDROID_BINDER_IPC=y`, `CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"`, **`CONFIG_ANDROID_BINDER_IPC_32BIT=y`** — selects binder protocol 7 (32-bit wire fields) |
| SELinux | `CONFIG_SECURITY_SELINUX=y`, `CONFIG_SECURITY_SELINUX_DEVELOP=y`, `CONFIG_AUDIT=y`; tree sets `SELINUX_IGNORE_NEVERALLOWS := true` and has device policy updates titled "make SELinux enforcing work" |
| Memory/cgroups | `CONFIG_CGROUPS=y`; `CONFIG_MEMCG` and `CONFIG_NAMESPACES` are **not set** |
| GPU | `CONFIG_MALI400=m`; `TARGET_GPU_PLATFORM := utgard`; no KVM/64-bit support expected |
| Modules | `CONFIG_MODULES=y`; Mali, WLAN, and other modules are loaded from the ramdisk/system module paths |
| Misc | `CONFIG_DEVTMPFS` is not set; `CONFIG_SYSVIPC=y`; `CONFIG_KEYS=y`; `CONFIG_SECCOMP=y`; `CONFIG_SECCOMP_FILTER=y` |
| Kernel toolchain | `arm-eabi-4.8` path in the common board config |
| Verified by | Source inspection only; no kernel image was built or booted here |

The original bring-up developer, djeman, wrote in 2022 that Oreo failed because no compatible Mali GPU driver interface was available. The 2026 port is reported to boot, so the new tree must have addressed or worked around that. **This project has not reproduced how.** Reproducing the base build is therefore an early milestone task, not an assumed fact.

## 6. Partition and layout constraints

From `BoardConfigCommon.mk` and recovery fstab:

| Partition | Build-time size | Consequence |
| --- | --- | --- |
| boot | 20 MiB | Any MIUI boot ramdisk changes must stay inside this limit. |
| recovery | 20 MiB | TWRP must fit. |
| system | **2,048 MiB** | Final port system image must fit here. Base uses ~938 MiB; donor system needs ~2,395 MiB. |
| cache | 200 MiB | Do not count on cache for large app storage. |
| userdata | 5,272,223,744 bytes | Main free space for apps, but MIUI apps installed in `/data` are not the same as system apps. |
| persistent | 10 MiB | Do not wipe. |
| vendor / product / system_ext / super | **Absent** | No Treble vendor partition and no dynamic-partition `super`. Vendor files go into `/system/vendor` and `/system/lib`. |

The 8 GB eMMC is small. A port that installs extra MIUI apps into `/data` plus A/B-style OTA slots is not realistic. The base is A-only.

### What changing the system partition would mean

Resizing `SYSTEM` is not a configuration switch. It requires changing the Samsung partition table and flashing with Odin/repartition, or using a custom PIT, and it puts the bootloader, EFS, and data at risk. The base tree even says "fix this up by examining /proc/mtd on a running device", so the listed size is not a measured device fact. The project should first try to fit inside the existing partitions. If a repartition is ever considered, it needs a verified full backup, exact device-specific PIT data, and a documented rollback path. **Do not assume that changing partition size makes Android 9 or MIUI work with the old kernel.**

## 7. SELinux

- The base includes an enforcing SELinux policy and device-specific domains. One recent commit says "make SELinux enforcing work".
- `SELINUX_IGNORE_NEVERALLOWS := true` is a build workaround, not a reason to ship permissive mode.
- For MIUI integration, new services, app data files, properties, and native libraries will need policy. Log denials with `audit2allow` and write narrow rules.
- A permissive boot is acceptable only as a temporary diagnostic step on an unlocked test phone. It must be clearly marked and must not be the final configuration.
- Android 9 verified boot, `vbmeta`, and dm-verity behavior must be checked on the actual boot chain. The base is non-Treble, so do not copy the donor's `vbmeta.img`.

## 8. Hardware abstraction and vendor blobs

The base is a legacy, non-Treble Android 9 port. It uses:

- binderized HIDL services in the legacy system image: audio 2.0, Bluetooth 1.0, camera provider 2.4 (legacy), GNSS 1.0, graphics allocator 2.0/mapper 2.0/composer 2.1, keymaster 3.0, light 2.0, memtrack 1.0, power 1.0, sensors 1.0, USB 1.0, vibrator 1.0, Wi-Fi 1.0, and NXP NFC.
- Samsung/Spreadtrum proprietary binaries from the J3 vendor trees, copied mostly into `/system/bin`, `/system/lib`, and `/system/vendor`.
- Compatibility shims: GPS, ION, RIL protobuf, STLport, and process SDK overrides for camera, media, audio, and their HIDL services. Those overrides make old vendor code look like API 22 to the linker/runtime.
- Legacy camera HAL1 with a compatibility provider, TinyALSA audio, and Spreadtrum gralloc/composer.

These are the components that MIUI's framework and apps must call through standard Android APIs. **They are not candidates for replacement with Redmi 6A libraries.**

## 9. Gaps to close before MIUI integration

| Gap | Why it blocks MIUI | Required action |
| --- | --- | --- |
| Binder protocol | J3 kernel/userspace use protocol 7 (32-bit wire ABI); Redmi 6A/7A MIUI 11 is `arm32_binder64` (protocol 8, 64-bit-wide wire ABI) | Implement and test protocol 8 on the 32-bit ARM 3.10.100 kernel and J3 userspace, or use the documented fallback; see [binder-decision.md](binder-decision.md) |
| Full source manifest verification | Vendor/common revisions are recovered and pinned in `manifest/`; 7-project subset sync and commits verified; full sync and build are not yet tested | Sync all 718 projects from `manifest/lineage-16.0-j3xnlte-pinned.xml` on a suitable build host, build, and record the effective manifest |
| Base build reproduction | Only third-party binary reports exist | Build the ROM from pinned sources; verify boot and each base feature independently |
| System size | Donor system is ~2,395 MiB before vendor/J3 additions; limit is 2,048 MiB | Build a measured fit plan with a hard budget and debloat list; treat repartition as last resort |
| Platform signatures | MIUI privileged apps expect Xiaomi's platform certificate/shared UIDs | Prototype a signature strategy before framework work; document security consequences |
| Base hardware bugs | GPS and NFC on FN are reported broken; FM audio has a user report | Do not promise these; investigate only after core features work |
| RAM/CPU/GPU budget | 1.5 GB RAM, Cortex-A7, Mali-400, no Vulkan | Measure boot time, memory, and UI performance early; remove unneeded MIUI services |
| OTA metadata device list | Base OTA allows `j3xlte`, `j2xlte`, and others | Port ZIP must assert only `j3xnlte`/SM-J320FN to prevent cross-flashing |

## 10. Sources

- XDA LineageOS 16 thread: https://xdaforums.com/t/rom-unofficial-stable-lineageos-16-0-for-the-samsung-galaxy-j3-2016-sm-j320f-sm-j320fn.4813959/
- Gitea source organisation: https://git.pawlick.ing/kangenterprises/
- GitHub mirror: https://github.com/lineage-j3xnlte
- TWRP thread and kernel note: https://xdaforums.com/t/recovery-twrp-3-7-0-9-0-for-samsung-galaxy-j3-2016-sm-j320fn-f-g-m-h-w8-unofficial.4418933
- Android 9 GSI binder note: https://source.android.com/docs/core/tests/vts/gsi
- LineageOS 64-bit binder change on a 32-bit kernel (msm8916 example): https://review.lineageos.org/q/8d9083d5d3935803925f99202ee63193989e803f
- Kernel binder 64-bit backport discussion for 32-bit systems: https://lists.infradead.org/pipermail/linux-arm-kernel/2017-August/528112.html
- Project binder engineering decision and source evidence: [binder-decision.md](binder-decision.md)
- Full manifest verification report: [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md)
