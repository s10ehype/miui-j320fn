# Porting guide

Research checked: **2026-12-28**. This is a staged plan with gates. It is not a claim that any stage has passed.

## 0. Rules that apply to every stage

- Back up the phone before every flash: TWRP Nandroid of boot, system, data, cache, EFS, and preload, plus separate copies of EFS, `prodnv`, `PERSDATA`, and modem partitions. Store backups outside the phone.
- Never flash a donor `boot.img`, `vbmeta.img`, preloader, bootloader, modem, or firmware image.
- Do not overwrite the J3 kernel without a written reason, patch records, and tests. The only currently anticipated kernel change is binder protocol-8 work; see [binder-decision.md](binder-decision.md).
- Keep Xiaomi files and J3 blobs out of Git. Record hashes and provenance.
- Use TWRP/LineageOS only on a phone you own or are authorised to modify. Unlocking may wipe data and trip Knox.
- Every flashable file needs a device assertion for `j3xnlte` / `SM-J320FN`.
- Log every attempt with date, base commit, donor build, changed files, result, and rollback.

## 1. Stage map

| Stage | Goal | Gate before next stage |
| --- | --- | --- |
| P0 | Verify device, unlock, install TWRP, back up | Model/partition/backup checklists complete |
| P1 | Reproduce the Android 9 base from pinned source | Base builds, boots, and passes a smoke test |
| P2 | Settle binder protocol 8 (or fallback) | Protocol-8 kernel/userspace passes base testing, or the fallback is approved |
| P3 | Acquire and audit donor firmware | Donor inventory, size budget, signature findings, collision list |
| P4 | Integrate MIUI framework and core services | `system_server` boots to a usable SystemUI/launcher with no fatal errors |
| P5 | Integrate MIUI apps and visual assets | Priority apps open and use J3 hardware through Android APIs |
| P6 | Hardware and stability bring-up | Compatibility table filled with measured results |
| P7 | Package, test, and release | Signed/checksummed ZIP restored from clean stock + TWRP and re-tested |

## 2. P0 — Device verification and safety

1. Confirm model and hardware using [hardware.md](hardware.md).
2. Enable OEM unlocking in developer options. Back up all user data.
3. Flash the unofficial TWRP build for the `j3xlte` group (`SM-J320FN/F/G/M`) from the TWRP thread. Verify touch and that the correct storage is mounted. Known TWRP notes include old touch-as-mouse behavior and SD-card mount issues; use the most recent build and check.
4. Back up at minimum:
   - full Nandroid: boot, system, data, cache, recovery, EFS, preload;
   - raw backups of `efs`, `prodnv`, `PERSDATA`, `l_modem`, `l_ldsp`, `l_gdsp`, `l_fixnv2`, `pm_sys`, `l_warm` if present;
   - copy of stock firmware for the exact build;
   - copies stored on a computer and another medium.
5. Record the current `getprop`, `/proc/partitions`, `blockdev --getsize64` values, and TWRP version in a local file (not in Git).

**Rollback:** restore the Nandroid, or flash stock firmware with Odin. Test that the backup restores *before* modifying the phone further.

## 3. P1 — Reproduce the Android 9 base

Do not start from an unknown ZIP. Build the base from source.

1. Use the pinned manifest in [manifest/](../manifest/README.md), described in [android9-base.md](android9-base.md) and [build-guide.md](build-guide.md). Every project is pinned by full commit SHA, not a branch name.
2. Build `lineage_j3xnlte-userdebug` from the pinned manifest.
3. Save the build's `system/build.prop`, package metadata, SHA-256 hashes, and full `repo manifest -r` output.
4. Flash only on the test phone after backups. First boot may take several minutes; record it.
5. Run the base smoke test:
   - boots to home screen; touch and display work;
   - screen brightness changes;
   - speaker, headset, earpiece, and microphone work in calls and recordings;
   - rear and front camera take photos and video;
   - Wi-Fi connects, stays connected, and transfers data;
   - Bluetooth scans and pairs;
   - SIM is detected; calls, SMS, and mobile data work;
   - GPS behaviour is recorded (reported broken);
   - sensors, internal storage, SD card, charging, and battery reporting are recorded;
   - NFC is recorded (reported broken on FN);
   - record all failures.

**Gate:** a reproducible, independently tested base. If the base cannot be built or shows more failures than reported, fix or document that before touching MIUI.

## 4. P2 — Binder protocol decision and implementation

The recorded engineering decision is in [binder-decision.md](binder-decision.md). The target is **binder protocol 8** (64-bit-wide wire fields) on the existing **32-bit ARM** kernel and userspace, after the P1 base build gate. It is not a 64-bit CPU, kernel, or userspace change.

### Option 1 (target): protocol 8 on the J3 kernel and userspace

Work outline:

1. Keep the protocol-7 base boot and system images as rollback. Reproduce and test the base first (P1).
2. Port ARM 8-byte `get_user()` support (`__get_user_8` / `__get_user_lo8`) from upstream ARM patch 8091/2 or the msm8916 3.10 reference into the J3 kernel. Do not overwrite `uaccess.h` blindly; its layout differs.
3. Clear `CONFIG_ANDROID_BINDER_IPC_32BIT` in `j3xnlte_lineage_defconfig`. Review 64-bit `binder_size_t` checks in the binder allocator/paths and review binder security fixes against a maintained Android 3.10/4.9 tree.
4. Add `TARGET_USES_64_BIT_BINDER := true` to `BoardConfigCommon.mk` and clean-rebuild userspace so `libbinder`/`libhwbinder` are built for protocol 8. Do not copy donor binder libraries.
5. Audit J3 prebuilt vendor binaries that link `libbinder.so` (the partial subset scan found `libynoise.so`, two `libGLES_mali.so` copies, `libims_engine.so`, `libwrappergps.so`, and `gpsd`; re-scan the full vendor trees). Test them with the rebuilt binder library.
6. Build and validate: kernel config shows protocol 8, `/dev/binder`/`/dev/hwbinder`/`/dev/vndbinder` handshake succeeds, `servicemanager`/`hwservicemanager`/`vndservicemanager` start, a 32-bit binder client/service round-trip succeeds, and the full P1 smoke test passes.
7. Keep kernel changes as reviewed patches in `patches/kernel/` with a rollback boot image.

**Pass condition:** base Android 9 works with protocol 8 and a small 32-bit test client/service using protocol 8 succeeds.

**Stop condition:** if the protocol-8 kernel or userspace causes regressions that cannot be fixed, restore the protocol-7 images and use the fallback below.

### Option 2 (fallback): keep protocol 7 and limit donor native code

Keep the working protocol-7 base and integrate only MIUI Java, resource, DEX, and visual components that do not bring protocol-8 native binder libraries or services. MIUI service sources are not available, so rebuilding donor native code for protocol 7 is not a practical first route. Expect reduced MIUI completeness or missing functionality; document every limitation honestly.

### Explicit non-solution

Do not copy Redmi 6A `libbinder.so` or `libhwbinder.so` into the J3 system. Binder requires the kernel and every process to use the same protocol version; mixing them fails immediately or corrupts IPC. Do not switch to a 64-bit kernel or userspace (unsupported by the Cortex-A7).

## 5. P3 — Donor acquisition and audit

1. Download the chosen official Xiaomi firmware into a local directory outside Git.
2. Verify the published hash before use. If only a filename-prefix hash is available, compute the full MD5/SHA-256 locally and record both.
3. Extract the recovery ZIP, then the block data (`system.new.dat.br`, transfer lists, boot image). Prefer inspecting with read-only tools. Do not flash donor images.
4. Produce `donor-inventory.txt` (local only) with:
   - build fingerprint, device, SDK, security patch;
   - every top-level directory and APK/JAR/So name;
   - SHA-256, size, and ABI of native files;
   - framework jars, resource packages, and `BOOTCLASSPATH` / `SYSTEMSERVERCLASSPATH`;
   - privileged apps, shared user IDs, and signing certificate digests;
   - permissions XML, default-grant permissions, and privapp allowlists;
   - init services/rc files and properties referenced by MIUI components;
   - native library dependencies (`readelf -d`) and SONAME collisions with the J3 system.
5. Compare the donor's J3-relevant requirements with the J3 base. For each donor file, choose: **add**, **merge**, **replace with J3 version**, **drop**, or **needs research**.
6. Make a size budget table. Start from the J3 system image (about 938 MiB data), add planned MIUI components, and keep the final raw image plus filesystem overhead under 2,048 MiB. If it does not fit, cut optional apps/assets before considering any partition change.
7. Record legal restrictions on each donor component.

**Gate:** a reviewed donor manifest, size budget, signature report, native collision report, and no unexplained donor binaries in the build.

## 6. P4 — MIUI framework and core services

Work in small, reversible steps. Do not replace the whole `system/framework` directory in one move.

Suggested order:

1. **Resource baseline:** add MIUI resource packages and overlays without changing AOSP resource IDs. Boot and check `system_server`.
2. **Framework classes:** add MIUI framework jars and classes needed by SystemUI and Settings. Resolve duplicate classes and verify boot classpath order.
3. **Core services:** add MIUI services one at a time through reviewed `SystemServer`/init patches. Watch `logcat` for `ClassNotFoundException`, `NoSuchMethodError`, `UnsatisfiedLinkError`, SELinux denials, and signature failures.
4. **Signature prototype:** with one privileged MIUI app, test the signature/shared-UID strategy. Decide and document the final approach, including security effects.
5. **MIUI SystemUI:** bring up status bar, notification shade, Quick Settings/Control Center, lock screen, recents, and navigation. Adapt to 720 × 1280, 16:9, physical keys, and no cutout.
6. **Launcher and Settings:** add the MIUI launcher and Settings, connect to real J3 system services, and remove or hide controls for missing Xiaomi hardware.

Debug method:

- Use `adb logcat -b all`, `dmesg`, and `/sys/fs/pstore`/`/proc/last_kmsg` (if present) after a failed boot.
- Use TWRP to pull logs from `/data/system/dropbox`, `/data/tombstones`, and `/data/anr`.
- Keep a "known good" boot and system image to restore quickly.
- Change one subsystem per build where practical.

**Gate:** stable system boot into MIUI SystemUI/launcher, with Settings opening and no repeating system_server crash.

## 7. P5 — MIUI applications and visual assets

Priority order:

1. Launcher, Settings, notification shade/control center, lock screen, recents.
2. Gallery, File Manager, Music, Calculator, Clock, Notes.
3. Themes and Security.
4. Fonts, sounds, wallpapers, boot animation, icons.

For each app:

- confirm licence and signature status;
- list required permissions, services, providers, libraries, and Xiaomi accounts;
- test both cold start and normal use on the J3;
- verify it uses J3 storage, camera, audio, and network APIs, not hardcoded Xiaomi paths or vendor extensions;
- remove or disable features that need missing hardware (for example dual-SIM features on a single-SIM unit, NFC payments, Xiaomi-specific camera lenses, 18:9-only UI).

Visual adaptation:

- 720 × 1280 boot animation (use J3-compatible OpenGL ES/EGL capabilities; test with the J3 video/animation path).
- Wallpapers cropped for 16:9.
- Sounds tested at safe volume, including ringtone, alarm, notification, lock/unlock, and camera sounds.
- Fonts checked for missing glyphs and memory footprint.
- System icons tested at 320 dpi.

**Gate:** required apps are usable enough to demo the real MIUI experience. Features that are missing or need Xiaomi services are listed in [compatibility.md](compatibility.md) as partially working or not working.

## 8. P6 — Hardware and stability bring-up

Use the repeatable test suite in [hardware-test-suite.md](hardware-test-suite.md). Record measured results in [compatibility.md](compatibility.md). Test every row on the actual J3. Repeat tests after kernel, framework, SELinux, and app changes.

Focus areas for MIUI on this device:

- **Memory:** 1.5 GB RAM. Measure free RAM, launcher reloads, and background app kills. Remove optional MIUI services if needed.
- **Graphics:** Mali-400 with legacy HWUI OpenGL. Verify scrolling, animations, notification shade blur/transparency (if present), and camera preview. Disable visual effects that depend on newer GPU features.
- **Audio:** calls, speaker, earpiece, headset, microphone, recording, FM (if possible), and volume keys. MIUI audio resources/policy must not break J3 routing.
- **RIL:** SIM, calls, SMS, data, airplane mode, and SIM removal/reinsert. Never change modem/NV partitions unless a specific fix is proven.
- **Camera:** MIUI Camera/Gallery may assume 13 MP and 18:9 preview. Verify J3 8 MP/5 MP sensors, video recording, flash, and front camera. If MIUI Camera cannot be made reliable, document the limitation and keep a working J3 camera path; do not claim the MIUI camera works.
- **Wi-Fi/Bluetooth:** reconnect after sleep, hotspot, Bluetooth audio/calls, and MAC address stability.
- **SELinux:** run with enforcement and collect all denials.
- **Charging/battery:** offline charging, charge-only mode, battery percentage, and temperature reporting.

**Gate:** every compatibility row has a measured status, with logs or reproduction steps for failures.

## 9. P7 — Recovery-flashable ZIP

When a tested system exists, package only the port output.

ZIP requirements:

- Installer asserts `ro.product.device` / `ro.product.model` or uses the updater assert for `j3xnlte` / `SM-J320FN`. Do not inherit the base OTA's broader device list.
- Mounts and writes `system`; writes the J3-compatible `boot.img` only if the port changed the ramdisk. Never include preloader, modem, EFS, or donor boot images.
- Uses `system.transfer.list` + `system.new.dat.br`/`.dat` or a raw `system.img` in the format supported by the target TWRP.
- Sets file contexts and permissions correctly. Uses `set_metadata`/`set_metadata_recursive` as appropriate.
- Does not wipe `data`, `cache`, EFS, modem, or internal SD unless the user explicitly chooses a clean flash. State that data wipe is required when moving from a different base or when encryption/signature changes require it.
- Includes a build info file with device, base revision, donor build, changes, and date.
- Is tested by flashing over a clean stock ROM + TWRP, then again over a previous build (dirty flash) if that is supported.
- Publishes SHA-256 checksums and a source offer for GPL kernel code.
- Is clearly labelled **test build**, not stable, until the compatibility criteria are met.

Installation instructions and backup/recovery procedure must be complete before any public download. Do not distribute a ROM containing Xiaomi proprietary files without permission. See [NOTICE](../NOTICE).

## 10. When something fails

| Symptom | First checks |
| --- | --- |
| No boot / black screen | Boot image format and base offsets, DTB, kernel cmdline, ramdisk init, partition size; restore backup. |
| Boot animation loop | `logcat` via adb/TWRP, `dmesg`, zygote restart reason, boot classpath, resource IDs, SELinux denials. |
| system_server crash loop | Last tombstone/dropbox log, `NoClassDefFoundError`/`NoSuchMethodError`, missing native lib, signature failure, malformed framework jar. |
| UI crashes immediately | SystemUI permissions, shared UID/signature, missing resources/overlays, density/screen config, native lib ABI. |
| No SIM / radio | RIL daemon and shim list, SELinux, `rild` logs, baseband state; do not flash other modems. |
| Camera fails | J3 camera provider/HAL first with base app, camera process SDK override, gralloc usage bits, permissions; then test MIUI app. |
| Random reboots | Kernel logs/pstore, memory pressure, watchdog, SELinux neverallow or module issues. |

If a step is technically impossible with the current kernel or hardware, stop, explain the exact barrier, and investigate alternatives (for example a different donor, a newer kernel backport, or a narrower feature set). Do not hide the limitation behind a themed replacement and call it MIUI.
