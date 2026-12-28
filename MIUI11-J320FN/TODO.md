# TODO and milestones

Research checked: **2026-12-28**.

> The original brief ended in the middle of "Milestone 2 — Android 9 foundation". The remaining milestones below are a proposed continuation. Edit them when the full milestone list is available.

## Current state

- Milestone 1 (research) has a documented baseline.
- A build attempt on 2026-12-28 confirmed that the Freebuff VM cannot sync/build the full Android 9 tree (disk, RAM, cores, no JDK). A 7-project pinned subset synced successfully. See [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md).
- **No port build, kernel change, or device test exists.** No ROM checksum exists.
- Compatibility table: every port feature is **Not working** because no build has been demonstrated.

## Milestone 1 — Research (baseline done)

- [x] Verify SM-J320FN specifications against public sources and source trees.
- [x] Correct the SoC/GPU/original Android errors in the brief.
- [x] Document original firmware and partition limits from build-tree evidence.
- [x] Identify the Android 9 base and its source repositories.
- [x] Identify and compare MIUI 11 Android 9 donor candidates.
- [x] Measure donor system/vendor image data sizes from the remote package.
- [x] Identify binder-width, system-size, and signature barriers.
- [x] Document licence restrictions.
- [x] Create repository structure and initial documentation.

Still needed to finish M1 on a real unit:

- [ ] Record the exact model (`SM-J320FN` or `/DD`), serial redacted, firmware build, and partition sizes.
- [ ] Confirm sensor list, NFC presence, RAM/storage, and camera modules on the actual unit.
- [ ] Photograph/record the "About phone" and download-mode screens for the local test log.

## Milestone 2 — Android 9 foundation

- [x] Recover the missing base dependencies and create a fully pinned manifest (see [manifest/README.md](manifest/README.md); manifest validated, full sync/build not run).
- [x] Verify a 7-project pinned subset fetches and matches all SHAs on 2026-12-28 (see [logs/2026-12-28-subset-sync.log](logs/2026-12-28-subset-sync.log)).
- [ ] Reproduce the LineageOS 16.0 `j3xnlte` base build from the pinned manifest on a host with enough disk, RAM, CPU, and JDK.
- [ ] Save the first base checksum and build/test log.
- [ ] Run the base smoke test; record real results for every feature.
- [ ] Decide the binder-width strategy:
  - [ ] Validate a 64-bit binder backport for the 3.10.100 kernel with the J3 userspace, **or**
  - [ ] Document why that fails and approve an alternative.
- [ ] Re-run the base smoke test after the binder change.
- [ ] Check whether a 2,048 MiB system image plus any planned MIUI additions can fit; write a size budget.

**Gate:** reproducible Android 9 base that boots and works on the J3, with a chosen binder strategy. Do not integrate MIUI before this gate.

## Milestone 3 — Donor audit and fit plan

- [ ] Choose the exact Redmi 6A MIUI 11 build (V11.0.8.0 vs V11.0.9.0, or a documented alternate donor).
- [ ] Download official firmware locally; verify and record full hashes.
- [ ] Extract and inventory framework, services, SystemUI, apps, resources, native libraries, permissions, and certificates.
- [ ] Produce the native-library collision report against the J3 base.
- [ ] Produce the privileged-app/signature report.
- [ ] Produce the final size budget and removal list.
- [ ] Confirm the legal position for every component intended for any distributed build.

**Gate:** reviewed audit, fit plan, and signature strategy.

## Milestone 4 — Core MIUI bring-up

- [ ] Add MIUI resource packages without changing AOSP resource IDs; boot test.
- [ ] Add MIUI framework classes/jars; resolve classpath conflicts; boot test.
- [ ] Add core MIUI services one at a time; collect logs.
- [ ] Prototype signature handling with one privileged MIUI app; choose and document the method.
- [ ] Bring up MIUI 11 SystemUI: status bar, notification shade, Quick Settings/Control Center.
- [ ] Bring up MIUI launcher, lock screen, recents, and Settings.
- [ ] Adapt layout to 720 × 1280, 16:9, 320 dpi, physical navigation keys.
- [ ] Add narrow SELinux policy and test enforcing.

**Gate:** stable boot to MIUI SystemUI/launcher and a usable Settings app.

## Milestone 5 — Applications and visual assets

- [ ] MIUI Gallery, File Manager, Music, Calculator, Clock, Notes.
- [ ] MIUI Themes: test offline/local themes first; record Mi Account/cloud limits.
- [ ] MIUI Security: permission and privacy features that use J3-supported APIs.
- [ ] MIUI 11 icons, fonts, sounds, ringtones, alarms, notifications.
- [ ] 720 × 1280 wallpapers and boot animation.
- [ ] Remove or hide features for missing Xiaomi hardware/services; document every removal.

**Gate:** priority apps and assets are demonstrated on the phone and listed in the compatibility table.

## Milestone 6 — Hardware, performance, and stability

- [ ] Test every row in [docs/compatibility.md](docs/compatibility.md).
- [ ] Resolve or document camera-video, audio-route, RIL, Wi-Fi drop, Bluetooth, sensors, charging, and storage issues.
- [ ] Measure memory use and launcher reloads on 1.5 GB RAM.
- [ ] Test 30-minute stability and reboot cycles.
- [ ] Keep SELinux enforcing; fix denials.
- [ ] Re-test after every kernel or framework change.

**Gate:** no unknown critical failures; all failures have reproduction steps and are listed as known issues.

## Milestone 7 — Packaging and release

- [ ] Create the TWRP ZIP template and installer with strict `j3xnlte`/SM-J320FN assertion.
- [ ] Test clean flash from stock + TWRP after a full backup.
- [ ] Test rollback/restore.
- [ ] Add SHA-256 checksums, build info, installation steps, wipe guidance, known issues, and recovery procedure.
- [ ] Confirm redistribution permission **or** keep the ROM private and publish only patches/docs.
- [ ] Publish a test build clearly labelled as such. Do not call an untested build stable.

## Immediate next actions (in order)

1. Secure a physical SM-J320FN and complete P0 backup/verification.
2. Reproduce the Android 9 base from the pinned manifest on a suitable build host; save the compile log and ROM checksum and run the smoke test.
3. Prototype the 64-bit binder change and re-test the base.
4. Complete the donor audit and signature/size plan.
5. Only then start framework/SystemUI integration.
