# TODO and milestones

Research checked: **2026-12-28**.

> The original brief ended in the middle of "Milestone 2 — Android 9 foundation". The remaining milestones below are a proposed continuation. Edit them when the full milestone list is available.

## Current state

- **Repository publication and CI (2026-12-28):** PR #2 was merged into `main` as `6d17d30`. GitHub Actions runs [52396834397](https://github.com/s10ehype/miui-j320fn/actions/runs/52396834397) (pull request) and [52397167870](https://github.com/s10ehype/miui-j320fn/actions/runs/52397167870) (merged `main`) completed as expected; all jobs passed except the revision-availability job, which is skipped on pull requests by design. A follow-up cleanup and bug-fix pass is recorded in [docs/cleanup-2026-12-28.md](docs/cleanup-2026-12-28.md).
- Milestone 1 (research) has a documented baseline.
- **Manifest verification (2026-12-28):** all **718/718** full-manifest projects and **9/9** overlay projects are reachable at their pinned commits. No repository, URL, or revision problem was found. See [docs/manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md) and [logs/2026-12-28-manifest-verification.log](logs/2026-12-28-manifest-verification.log).
- **Build-environment validation (2026-12-28):** build scripts were checked and tested on this VM; requirements were corrected (LineageOS 16 needs Python 2.7 as `python`, and its pinned source includes JDK 8/9 prebuilts). A full sync and compile still cannot run here. See [docs/build-environment-validation-2026-12-28.md](docs/build-environment-validation-2026-12-28.md).
- **Binder decision:** target binder protocol 8 (64-bit-wide wire ABI) on the existing 32-bit ARM kernel/userspace after the protocol-7 base gate. This is a recorded decision and validation plan, **not an implemented or tested change**. See [docs/binder-decision.md](docs/binder-decision.md).
- **Donor audit:** remote audit selects Redmi 6A `cactus` MIUI 11 Global `V11.0.9.0.PCBMIXM` as primary and `V11.0.8.0.PCBMIXM` as alternate. The full firmware was not downloaded, extracted, or hashed locally. See [docs/donor-audit.md](docs/donor-audit.md).
- **Hardware test suite:** a repeatable suite and evidence template exist in [docs/hardware-test-suite.md](docs/hardware-test-suite.md). Every test is **NOT RUN**.
- A build attempt on 2026-12-28 confirmed that the Freebuff VM cannot sync/build the full Android 9 tree (disk, RAM, cores, Python 2.7, build packages). A 7-project pinned subset synced successfully. See [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md).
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
- [x] Verify every full-manifest project URL and pinned commit, plus all 9 overlay projects (718/718 and 9/9 passed on 2026-12-28; see [docs/manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md)).
- [x] Validate build scripts and host requirements as far as this VM allows (see [docs/build-environment-validation-2026-12-28.md](docs/build-environment-validation-2026-12-28.md); real full sync/build still not run).
- [x] Record the binder engineering decision and validation plan (protocol 8 target after the base gate, with a Java/resource-only fallback; see [docs/binder-decision.md](docs/binder-decision.md)). This does not mark the change as implemented or tested.
- [ ] Reproduce the LineageOS 16.0 `j3xnlte` base build from the pinned manifest on a host with enough disk, RAM, CPU, Python 2.7, build packages, and a supported Ubuntu 18.04/20.04 environment.
- [ ] Save the first base checksum and build/test log.
- [ ] Run the base smoke test; record real results for every feature.
- [ ] Validate the binder protocol-8 implementation on the 3.10.100 kernel with the J3 userspace, **or** document why it fails and approve the fallback.
- [ ] Re-run the base smoke test after the binder change.
- [x] Document an initial size budget and removal plan from remote donor measurements (estimate only; see [docs/donor-audit.md](docs/donor-audit.md)).
- [ ] Measure the actual final system image size and free space inside the 2,048 MiB partition.

**Gate:** reproducible Android 9 base that boots and works on the J3, with a validated binder strategy. Do not integrate MIUI before this gate.

## Automated checks

- [x] Manifest syntax, URL resolution, SHA pinning, unique path, and overlay consistency checks ([tools/verify-manifest-revisions.py](tools/verify-manifest-revisions.py)).
- [x] Fast repository checks for build configuration, checksums, shell syntax, PowerShell parsing (when `pwsh` is present), and relative documentation links ([tools/check-repository.py](tools/check-repository.py)).
- [x] Offline build-script host-check regression tests with stubbed missing tools ([tools/test-build-script.sh](tools/test-build-script.sh)).
- [x] GitHub Actions workflow for fast checks, Windows PowerShell syntax, and scheduled/manual full revision-availability checks ([.github/workflows/repository-checks.yml](.github/workflows/repository-checks.yml)).
- [x] Observe the GitHub Actions workflow pass on GitHub on 2026-12-28: PR run 52396834397 and merged-`main` run 52397167870. See [logs/2026-12-28-github-actions.log](logs/2026-12-28-github-actions.log).

## Milestone 3 — Donor audit and fit plan

- [x] Select primary and alternate Redmi 6A MIUI 11 builds: `V11.0.9.0.PCBMIXM` primary; `V11.0.8.0.PCBMIXM` alternate; final lock after local extraction.
- [x] Complete the remote donor audit: firmware identity, Android version, ABI, partition/data sizes, boot classpath, native/signing/resource risks, and sources (see [docs/donor-audit.md](docs/donor-audit.md); based on official server metadata and a public build dump, not a full local extraction).
- [ ] Download official firmware locally; verify and record full MD5/SHA-256 hashes.
- [ ] Extract and inventory framework, services, SystemUI, apps, resources, native libraries, permissions, and certificates from the local image.
- [ ] Produce the native-library collision report against the J3 base (requires local donor extraction and a built J3 base).
- [ ] Produce the privileged-app/signature report with exact certificate digests (remote summary exists; exact inspection pending).
- [ ] Produce the final measured size budget and removal list (initial estimate exists in [docs/donor-audit.md](docs/donor-audit.md)).
- [ ] Confirm the legal position for every component intended for any distributed build.

**Gate:** reviewed local extraction audit, measured fit plan, signature report, collision report, and legal decision.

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

- [x] Create a repeatable hardware test suite and evidence template (see [docs/hardware-test-suite.md](docs/hardware-test-suite.md); all tests are NOT RUN).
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

1. Secure a physical SM-J320FN and complete the P0 backup/verification in [docs/hardware-test-suite.md](docs/hardware-test-suite.md).
2. Reproduce the Android 9 base from the pinned manifest on a suitable build host (Ubuntu 18.04/20.04 or WSL2, 8+ cores, 16 GB+ RAM, 250 GB+ free disk, Python 2.7 as `python` plus `python3`, and the LineageOS 16 packages). Save the compile log, manifest snapshot, ROM checksum, and smoke-test results.
3. After the base gate, implement and test the protocol-8 binder change on the 3.10.100 kernel and J3 userspace; re-run the full hardware test suite.
4. Download the Redmi 6A donor locally, verify full hashes, extract it outside Git, and finish the collision, signature, resource, and measured size reports.
5. Only then start framework/SystemUI integration.
