# MIUI 11 Android 9 donor research

Research checked: **2026-12-28**.

## 1. What the donor must provide

A donor is more than "a phone that runs MIUI 11". For this port, the donor supplies the MIUI framework, services, SystemUI, launcher, settings, applications, resources, and visual assets. The J3 supplies the kernel, boot image, HALs, and vendor blobs.

The donor should match these constraints, in order:

1. **MIUI 11, not MIUI 10 or 12.** This is a fixed project requirement.
2. **Android 9 (API 28).** Mixing a MIUI 9/10-era framework with an Android 9 base adds avoidable API and resource conflicts.
3. **32-bit ARM application environment.** The J3 has no 64-bit userspace. A ROM whose apps and framework are `arm64-v8a` cannot run on it.
4. **A tractable binder-protocol match.** Android 9 MIUI donors with "arm32 + binder64" use 32-bit ARM kernels and apps with binder **protocol 8** (64-bit-wide wire fields). The J3 Android 9 kernel and userspace currently use **protocol 7**. The project's recorded target is a coordinated protocol-8 change after the base gate; see [binder-decision.md](binder-decision.md).
5. **A similar screen class.** The J3 is 720 × 1280 (16:9, 320 dpi). Most 2018–2019 Xiaomi budget phones are 720 × 1440, 720 × 1080, or 720 × 1520 (18:9 or taller). Overlays can adapt this, but layout and status-bar work is required.
6. **A usable firmware package.** We need an official or fan-archived package that is complete enough to audit. Recovery ZIPs are enough for framework auditing; fastboot packages expose the boot/vendor layout as well.
7. **Acceptable legal terms.** Xiaomi's agreement does not give permission to redistribute MIUI on non-Xiaomi hardware. See section 6.

## 2. Important ABI distinction

These are three different things:

- **32-bit SoC** — CPU instruction set is ARMv7 only.
- **32-bit Android userspace** — apps and system daemons run as 32-bit ARM processes, even if the CPU is 64-bit.
- **Binder protocol** — the kernel IPC wire format used by Android. Protocol 7 uses 32-bit wire fields; protocol 8 uses 64-bit-wide wire fields. "64-bit binder" is a common but misleading name for protocol 8: it does not require a 64-bit CPU or kernel. Android 9 GSIs and MIUI Pie donors often use protocol 8 with 32-bit ARM kernels and 32-bit userspace. The common label is **`arm32_binder64`** or **`arm_binder64`**.

The J3 CPU, kernel, and userspace are 32-bit ARM. The pinned `j3xnlte_lineage_defconfig` selects protocol 7:

```text
CONFIG_ANDROID_BINDER_IPC=y
CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"
CONFIG_ANDROID_BINDER_IPC_32BIT=y
```

Redmi 6A uses a 32-bit ARM Linux 4.9 kernel with protocol 8 and 32-bit apps. Therefore, a donor labelled `arm_binder64` is **not** a drop-in match on a protocol-7 J3, even though its apps are 32-bit. This is the main reason a simple "take the Redmi 6A system image and boot it" plan will fail. See [binder-decision.md](binder-decision.md).

Android's own GSI documentation explains that, since Android 9, both 32-bit and 64-bit GSIs use the 64-bit binder interface (https://source.android.com/docs/core/tests/vts/gsi). TrebleDroid's Xiaomi table lists Redmi 6A and Redmi 7A as `arm_binder64` (https://github.com/TrebleDroid/treble_experimentations/wiki/Xiaomi).

## 3. Candidate comparison

The "ABI / binder" column is about the **Android userspace**, not just the CPU.

| Device | Codename | SoC / CPU / GPU | Android + MIUI build evidence | Userspace / binder | Partition notes | Suitability for J320FN |
| --- | --- | --- | --- | --- | --- | --- |
| **Redmi 6A** | `cactus` | MediaTek Helio A22 (MT6761), 4× Cortex-A53 up to 2.0 GHz, PowerVR GE8320 | **Android 9, MIUI 11**. Global stable **V11.0.9.0.PCBMIXM** (2020-09-22; metadata SDK 28, build `PPR1.180610.011`). Earlier global/Russia MIUI 11 builds exist. | **32-bit ARM apps, 64-bit binder** (`arm_binder64`). XDA: "32bit ROM running on a 64bit processor"; Android 9 builds need ARM32-Binder64 GSI. | Official recovery ZIP contains separate `system.new.dat.br`, `vendor.new.dat.br`, `boot.img`, `vbmeta.img`; no `super.img`. System data ~2,395 MiB; vendor data ~297 MiB. | **Primary donor.** Same API level, MIUI 11, 32-bit apps, 2/3 GB RAM class, 720-pixel-wide display. Problems: binder64, Android 9 system-as-root with separate vendor, MediaTek base, 720×1440 18:9 assets, 13 MP camera app assumptions, system too large for J3's 2,048 MiB partition. |
| **Redmi 7A** | `pine` | Qualcomm Snapdragon 439, 8× Cortex-A53, Adreno 505 | **Android 9, MIUI 11**. Global builds include **V11.0.7.0.PCMMIXM** and earlier V11.0.x. | **`arm_binder64`**; 32-bit userspace, 64-bit binder. Community notes say it needs a 64-bit kernel for 64-bit GSIs, which confirms the 32-bit userspace by default. | TrebleDroid lists A/B; community thread describes system-as-root and unusual A-only vendor layout. Verify before use. | **Alternate donor.** Similar API/UI generation and RAM class. Worse fit: 720×1080 (18:9), Qualcomm/Adreno assets, more confusing A/B documentation, larger community firmware packages. |
| **Redmi 8A** | `olivelite` | Qualcomm Snapdragon 439, 8× Cortex-A53, Adreno 505 | **Android 9, MIUI 11**. Global builds include **V11.0.7.0.PCPMIXM**, **V11.0.6.0.PCPMIXM**, and **V11.0.1.0.PCPMIXM**. | **`arm_binder64`** per TrebleDroid. | A/B per TrebleDroid; large packages (~2.5–3.8 GB fastboot). | **Alternate, lower priority.** Newer, taller 720×1520 display, likely larger system footprint, more A/B coupling. |
| **Redmi 6** | `cereus` | MediaTek Helio P22 (MT6762), 8× Cortex-A53, PowerVR GE8320 | **Android 9, MIUI 11**. Global **V11.0.5.0.PCGMIXM** (2020-09-16). | **`arm_binder64`** per TrebleDroid. | TrebleDroid says A-only at launch, A/B-style when updated to Android 9. Separate system/vendor in ROM package. | **Alternate.** Same platform family as Redmi 6A but 8 cores, 3/4 GB RAM, and 720×1440 display. Its extra performance assumptions make it less representative of the 1.5 GB J3. |
| Redmi 5A | `riva` | Snapdragon 425, Cortex-A53, Adreno 308 | MIUI 11, but **Android 8.1**, not Android 9. Latest global V11.0.2.0.OCKMIXM; China V11.0.6.0.OCKCNXM. | CPU is 64-bit; firmware/ABI must be checked per build. | 16:9 720×1280, 2/3 GB RAM. | **Rejected as primary.** It matches the screen shape and low-end hardware, but not the required Android 9 base. Useful only as a secondary source of MIUI 11 visual resources if licensing allows. |
| Redmi Note 5 / Note 5 Pro | `whyred` | Snapdragon 636, Cortex-A53/A73, Adreno 509 | MIUI 11 on Android 9 (for example V11.x 20.x weekly and stable builds). | **`arm64-v8a`** userspace. | A-only, larger 1080p display. | **Rejected.** 64-bit framework/apps cannot run on the 32-bit J3 userspace, and the asset scale is wrong. |
| Redmi Note 7 | `lavender` | Snapdragon 660, Adreno 512 | MIUI 11 on Android 9. | **`arm64-v8a`**. | A-only, 1080p. | **Rejected.** Same reason. Ported MIUI 11 GSIs made from `lavender` exist, but they are ARM64 and not official donor firmware. |
| Redmi 7 | `onclite` | Snapdragon 632, Adreno 506 | MIUI 11 on Android 9. | **`arm64-v8a`**. | A/B, 720×1520. | **Rejected.** 64-bit userspace. |
| Redmi 8 | `olive` | Snapdragon 439, Adreno 505 | MIUI 11 on Android 9. | **`arm64-v8a`** per TrebleDroid. | A/B. | **Rejected.** 64-bit userspace, even though the SoC is shared with Redmi 7A/8A. |
| Redmi 9A | `dandelion` | MediaTek Helio G25, Cortex-A53 | Launched with **MIUI 12**, not MIUI 11. | `arm_binder64`. | A/B. | **Rejected for this project.** Wrong MIUI generation. |

### Why Redmi 6A is the primary pick

- It is the smallest, oldest MIUI 11 Pie device in the candidate set that still has a 32-bit application environment.
- It has official global firmware with a clear build number and metadata: `cactus`, Android 9, SDK 28, MIUI 11.0.9.0.PCBMIXM.
- Its 2 GB/3 GB RAM class and 5.45-inch 720-pixel-wide panel are closer to the J3 than the 3/4 GB Redmi 6 or 1080p phones.
- Its package layout is inspectable without a full download: separate ext4 system and vendor images, plus a `vbmeta` image. That matches the kind of data we need for an audit.

### Why Redmi 6A is still not a simple fit

- It is `arm32_binder64`, not pure 32-bit like the J3 kernel.
- It uses a MediaTek vendor stack. None of its vendor libraries or HALs are useful on a Spreadtrum J3.
- It is system-as-root with a separate vendor partition. The J3 base uses the legacy non-Treble layout.
- Its 720×1440 display is 18:9, while the J3 is 16:9. MIUI launcher grids, notification shade, control center, lock screen, and wallpapers need overlay work.
- Its full system data is about 2.34 GiB. It does not fit in the J3's 2.00 GiB system partition.
- Its MIUI apps are built against Xiaomi's platform signature and shared user IDs. See [architecture.md](architecture.md).

## 4. Firmware inventory for the primary donor

Official Redmi 6A Global MIUI 11 download pages and mirrors:

- Mirror listing with official Xiaomi CDN URL: https://droid-developers.com/firmware/redmi/redmi-6a
- Firmware page: https://xiaomifirmware.com/firmware/cactus
- Xiaomi ROM archive: https://roms.miuier.com/zh-cn/devices/cactus/
- MIUI ROM archive: https://miuirom.org/phones/redmi-6a

Selected build:

```text
Device: Redmi 6A (cactus)
ROM: MIUI 11 Global Stable V11.0.9.0.PCBMIXM
Android: 9 (SDK 28)
Build fingerprint: xiaomi/cactus/cactus:9/PPR1.180610.011/V11.0.9.0.PCBMIXM:user/release-keys
Security patch: 2020-08-01
Recovery ZIP: miui_HM6AGlobal_V11.0.9.0.PCBMIXM_ad95ef825f_9.0.zip
Size: 1,482,026,698 bytes
Mirror-reported MD5: ad95ef825f5c37cbf41869986a705467
Fastboot package: cactus_global_images_V11.0.9.0.PCBMIXM_20200916.0000.00_9.0_global_c0a9fb7059.tgz
```

**What was checked here:** On 2026-12-28 this project read the remote ZIP directory and selected metadata with HTTP range requests. It did not download the full 1.48 GB ZIP or verify the MD5 against the full file. The ZIP metadata says `pre-device=cactus`, SDK 28, and the fingerprint above.

**Why not V11.0.9.0 for early bring-up:** Some community reports say MIUI 11.0.9.0 on Redmi 6A causes problems for custom ROMs/TWRP and recommend 11.0.8.0 (see Xiaomi Firmware's cactus page). That is a community claim, not our test. For bring-up, compare V11.0.8.0.PCBMIXM and V11.0.9.0.PCBMIXM; prefer the build that audits cleanly. Record the exact choice in the build manifest.

### Package size measurement

This project parsed `system.transfer.list` and `vendor.transfer.list` from the recovery ZIP. In the v4 transfer-list format, each `new` command lists block ranges. Summing `end - start` gives the data blocks in the new image.

| Image in Redmi 6A ZIP | Image span from block count | Data blocks in `new` commands | Approx. written data |
| --- | --- | --- | --- |
| `system` | 625,486 blocks = **2,443.3 MiB** | 613,132 blocks | **2,395.0 MiB (2.34 GiB)** |
| `vendor` | 80,792 blocks = **315.6 MiB** | 76,144 blocks | **297.4 MiB** |
| `boot.img` | 67,108,864 bytes uncompressed in ZIP | — | 64 MiB image entry |
| `system.new.dat.br` stream | 1,281,600,016 bytes compressed in ZIP | — | Brotli-compressed block data |

Compare with the J3 Android 9 base: system span 949.9 MiB, 937.9 MiB of new data, in a 2,048 MiB partition.

**Conclusion:** Even if all donor vendor libraries are discarded and only the MIUI system is used, at least **~347 MiB** must be removed from the donor system before it can fit in the J3 system partition. Real integration also adds J3 vendor files, MIUI overlays, and port-specific fixes. A fit plan must target a system image below **2,048 MiB with free space** for the flashable ZIP step and first-boot dex2oat. Do not solve this by blindly resizing partitions; see [android9-base.md](android9-base.md).

## 5. Donor roles, and what must not come from the donor

**Can be used from Redmi 6A (after licence and signature review):**

- MIUI framework jars and MIUI resource packages (`miui-framework`, `miui-services`, `framework-miui-res`, and related files; verify the exact list from the donor).
- MIUI SystemUI, launcher, Settings, notification/control-center components, recents, lock screen.
- MIUI Gallery, File Manager, Music, Calculator, Clock, Notes, Themes, Security, and their resources.
- MIUI fonts, sounds, ringtones, wallpapers, icons, boot animation, and theme assets, subject to redistribution restrictions.
- Permissions XML, privapp allowlists, shared-library lists, overlay templates, and init snippets as **references**.

**Must stay from the J3/LineageOS 16 base:**

- Kernel, DTB, kernel modules (`mali.ko`, `sprdwl.ko`, etc.), boot ramdisk, and first-stage init.
- Samsung/Spreadtrum vendor blobs and firmware: RIL/modem, WLAN, Bluetooth, camera, audio, sensors, gralloc/HWComposer/ION, GPS, NFC, charger, thermal, and storage configuration.
- `fstab`, partition mappings, `ueventd` rules, device-specific SELinux policy, and hardware permissions.
- J3 hardware HALs and their init services.

**Must be built or adapted for the port:**

- Binder protocol-8 kernel/userspace change (on 32-bit ARM; not a 64-bit architecture), or a replacement of MIUI native services.
- `framework-res` and MIUI resource overlays for 720 × 1280 at 320 dpi.
- Combined `BOOTCLASSPATH` / `SYSTEMSERVERCLASSPATH` changes and corresponding SELinux rules.
- Platform signature strategy and `privapp-permissions` allowlists.
- Boot animation at 720 × 1280 and J3-compatible audio assets.
- Any MIUI service that assumes Xiaomi hardware, MediaTek/Qualcomm vendor extensions, or a specific partition layout.

**Never take from the donor:**

- `boot.img`, `vbmeta.img`, `preloader`, `lk`, `tee`, `md1img`, modem/DSP images, or any Xiaomi firmware.
- Xiaomi vendor HALs, kernel modules, EGL/gralloc/camera/audio/RIL libraries, or firmware files.
- Xiaomi's `fstab`, partition table, SELinux policy as a whole, or `init.rc` as a whole.

## 6. Licensing and redistribution

Primary sources checked:

- Xiaomi Operating System User Agreement: https://terms.miui.com/
- Chinese version: https://terms.miui.com/doc/eula/cn.html
- MIUI ROM disclaimer: https://terms.miui.com/doc/miuirom.html

Key clauses (plain-language summary, not legal advice):

- **1.1:** Xiaomi owns the operating-system software and services.
- **2.1:** the user gets a personal, non-transferable, non-sublicensable, non-exclusive licence.
- **2.2:** use is for non-commercial purposes on a Xiaomi device; copying, altering, or creating derivative works needs permission. Commercial sale, copying, or distribution needs written permission.
- **2.3:** installing the software on non-Xiaomi devices needs Xiaomi's express permission.
- **1.3.3:** open-source components keep their own open-source licences.

What this means for the project:

- A public MIUI-for-J320FN ROM containing MIUI apps, framework, resources, or other proprietary Xiaomi files is legally restricted. The project must not distribute one without permission.
- Keep donor downloads and extracted files outside Git. Record hashes, inventories, and reproducible patch instructions instead.
- If a distributable result is desired, ask Xiaomi and other rightsholders for written permission, or design a clean-room, source-built replacement for every restricted component. A clean-room replacement may not meet the "genuine MIUI" goal and should be labelled honestly.
- XDA and other sites host ports, but hosting does not prove that redistribution is licensed.
- No conclusions here are legal advice. Get local legal review before a public release.

## 7. Donor decision

| Decision | Choice |
| --- | --- |
| Primary framework/UI donor | **Redmi 6A (`cactus`), MIUI 11 Global, Android 9**, prefer a build around V11.0.8.0.PCBMIXM or V11.0.9.0.PCBMIXM after audit |
| First alternate | Redmi 7A (`pine`), MIUI 11 Android 9 |
| Second alternate | Redmi 8A (`olivelite`) or Redmi 6 (`cereus`) |
| Rejected for donor role | All `arm64-v8a` phones; Redmi 5A because it is Android 8.1; Redmi 9A because it is MIUI 12 |
| Donor use | Framework, SystemUI, apps, resources, and visual assets only |
| Donor hard dependency to resolve first | Binder protocol 8 (64-bit-wide wire ABI) on a 32-bit ARM kernel. The J3 Android 9 kernel currently uses protocol 7; see [binder-decision.md](binder-decision.md). |
