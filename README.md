<p align="center">
  <img src="docs/assets/hero.svg" alt="Illustrative concept banner: MIUI 11 on Android 9 for the Samsung Galaxy J3 (2016), SM-J320FN" width="100%">
</p>

<h1 align="center">MIUI 11 on Android 9 for the Samsung Galaxy J3 (2016)</h1>

<p align="center">
  <strong>An evidence-first, independent port of MIUI 11 to the SM-J320FN (<code>j3xnlte</code>) on a pinned LineageOS 16.0 base.</strong><br>
  Target device: Samsung Galaxy J3 (2016) · Codename: <code>j3xnlte</code> · Base: Android 9 / API 28 · Donor: Redmi 6A MIUI 11
</p>

<p align="center">
  <a href="docs/android9-base.md"><img src="https://img.shields.io/badge/Android-9%20%28API%2028%29-3ddc84?style=for-the-badge&amp;logo=android&amp;logoColor=white" alt="Android 9, API 28"></a>
  <a href="docs/donor-research.md"><img src="https://img.shields.io/badge/MIUI-11%20target-ff6900?style=for-the-badge" alt="MIUI 11 target"></a>
  <a href="docs/hardware.md"><img src="https://img.shields.io/badge/device-SM--J320FN-1f6feb?style=for-the-badge" alt="Device: SM-J320FN"></a>
  <a href="docs/android9-base.md"><img src="https://img.shields.io/badge/base-LineageOS%2016.0-14b8a6?style=for-the-badge" alt="Base: LineageOS 16.0"></a>
</p>

<p align="center">
  <a href="#project-status"><img src="https://img.shields.io/badge/status-research%20baseline-f59e0b?style=flat-square" alt="Status: research baseline"></a>
  <a href="#project-status"><img src="https://img.shields.io/badge/ROM-not%20built%20yet-ef4444?style=flat-square" alt="ROM: not built yet"></a>
  <a href="docs/manifest-verification-2026-12-28.md"><img src="https://img.shields.io/badge/manifest%20pins-718%2F718%20%2B%209%2F9%20verified-22c55e?style=flat-square" alt="Manifest pins: 718/718 plus 9/9 verified"></a>
  <a href="docs/hardware-test-suite.md"><img src="https://img.shields.io/badge/hardware%20tests-not%20run-f97316?style=flat-square" alt="Hardware tests: not run"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-3b82f6?style=flat-square" alt="License: Apache 2.0"></a>
  <a href="https://github.com/s10ehype/miui-j320fn/actions/workflows/repository-checks.yml"><img src="https://github.com/s10ehype/miui-j320fn/actions/workflows/repository-checks.yml/badge.svg?branch=main" alt="Repository checks workflow"></a>
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#project-status">Status</a> ·
  <a href="#base-and-donor">Base and donor</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#key-technical-findings">Key findings</a> ·
  <a href="#roadmap">Roadmap</a> ·
  <a href="#verification-evidence">Evidence</a> ·
  <a href="#documentation-map">Docs</a> ·
  <a href="#quick-start-and-checks">Quick start</a> ·
  <a href="#hardware-test-suite">Hardware tests</a> ·
  <a href="#licensing-and-disclaimer">Legal</a>
</p>

> [!WARNING]
> **Research baseline only. No ROM exists.** No Android 9 base build, kernel change, or MIUI 11 port has been compiled, flashed, or tested by this project. `builds/` contains no ZIP or image, and there is no ROM checksum. Do not flash an untested image to a phone that holds data you need.

---

## Overview

This repository is the working home for a **genuine MIUI 11 port on Android 9** for the Samsung Galaxy J3 (2016), model **SM-J320FN** (codename `j3xnlte`). The goal is a phone that boots the J3 hardware stack and runs MIUI 11's real framework, SystemUI, launcher, Settings, stock applications, and visual system.

It is **not**:

- LineageOS 16 with a MIUI launcher, icon pack, and theme;
- a copied Redmi 6A system image with a J3 boot image attached;
- a repository of proprietary Xiaomi, Samsung, or Spreadtrum firmware;
- a claim that any third-party success report is this project's test result.

The project is independent and not affiliated with Xiaomi, Samsung, LineageOS, or TeamWin. It keeps proprietary files out of Git, records exact source pins, and reports only tests that were really run.

### Project at a glance

| Item | Position |
| --- | --- |
| Target device | Samsung Galaxy J3 (2016) **SM-J320FN**, codename `j3xnlte` (check single-SIM vs `/DD` on the unit) |
| SoC / CPU / GPU | **Spreadtrum SC9830I**, 4× ARM Cortex-A7, 32-bit ARM, **Mali-400 MP** |
| Memory / storage / display | 1.5 GB RAM · 8 GB eMMC listed (confirm on unit) · 5.0-inch **720 × 1280**, 16:9, 320 dpi |
| System partition | **2,048 MiB**; no separate `vendor`, `product`, or `super` partition |
| Base | Unofficial **LineageOS 16.0** for `j3xnlte`, Android 9 / API 28, Linux **3.10.100** kernel |
| Pinned manifest | **718** full-manifest projects + **9** overlay projects, all at full commit SHAs; **727/727** remote checks passed on 2026-12-28 |
| Primary donor | **Redmi 6A (`cactus`)**, MIUI 11 Global Stable **V11.0.9.0.PCBMIXM**, Android 9 / API 28 |
| Alternate donor | Redmi 6A (`cactus`), MIUI 11 Global Stable **V11.0.8.0.PCBMIXM** |
| Binder strategy | Target **protocol 8** (64-bit-wide wire fields) on the existing **32-bit ARM** kernel/userspace after the base build gate; fallback limits MIUI to Java/resource components |
| Current build state | **Not built.** None of the milestones past the research baseline are complete |
| Hardware test state | Test suite prepared; **every result is NOT RUN** |

## Project status

**Snapshot date: 2026-12-28.** No item below is a green light to flash a phone.

| Workstream | Status | What exists | What is still missing |
| --- | --- | --- | --- |
| Hardware and base research | **Done (documentary)** | Corrected SM-J320FN specs, base artifact metadata, partition limits in [docs/hardware.md](docs/hardware.md) and [docs/android9-base.md](docs/android9-base.md) | On-device checks on a real SM-J320FN |
| Manifest and source pins | **Verified 2026-12-28** | [Pinned manifest](manifest/lineage-16.0-j3xnlte-pinned.xml), [overlay](manifest/local_manifest.xml), 718/718 + 9/9 reachable; report in [docs/manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md) | Full `repo sync` (only a 7-project subset was synced on 2026-12-28) |
| Build tooling | **Validated offline / on this VM** | [build-base.sh](scripts/build-base.sh), [build-base.ps1](scripts/build-base.ps1), [build-base.cmd](scripts/build-base.cmd), regression tests, [check-repository.py](tools/check-repository.py), [GitHub Actions workflow](.github/workflows/repository-checks.yml) | Full build on a host with enough disk, RAM, CPU, Python 2.7, and LineageOS 16 packages |
| Android 9 base build | **Not started** | Pinned tree and build plan | Successful compile, ROM ZIP, real SHA-256, smoke test |
| Binder decision | **Decision recorded; not implemented** | Protocol-8 plan, rejected options, validation gate in [docs/binder-decision.md](docs/binder-decision.md) | Kernel `get_user()`/size-check work, clean userspace rebuild, device tests |
| Donor audit | **Remote audit done** | Firmware identity, ABI, sizes, signing and risk review in [docs/donor-audit.md](docs/donor-audit.md) | Local firmware download, full hashes, extraction, collision/signature reports |
| Hardware test suite | **Prepared; all tests NOT RUN** | 20 hardware/smoke tests plus 2 extended checks in [docs/hardware-test-suite.md](docs/hardware-test-suite.md) | Physical SM-J320FN, verified backup, real test results |
| ROM and release | **None** | No file in [builds/](builds/) | Everything from build to packaging, licence review, and rollback test |

## Base and donor

<p align="center">
  <img src="docs/assets/device-and-donor.svg" alt="Illustrative comparison: target Samsung Galaxy J3 (2016) on the left and primary donor Redmi 6A on the right, with a planned MIUI 11 platform bridge between them" width="100%">
</p>

<p align="center"><em>Illustrative concept art. The phones, interfaces, and sizes are abstract — these are not product photos, screenshots, or actual UI.</em></p>

The port keeps the J3 hardware foundation and takes only MIUI platform files from the donor. The donor is a reference for the MIUI software layer; its bootloader, kernel, vendor partition, firmware, and MediaTek hardware libraries are never copied.

| Aspect | Target: Galaxy J3 (2016) SM-J320FN | Primary donor: Redmi 6A (`cactus`) | Port rule |
| --- | --- | --- | --- |
| Platform | Spreadtrum SC9830I, 4× Cortex-A7, Mali-400 MP | MediaTek Helio A22, 4× Cortex-A53, PowerVR GE8320 | Keep J3 kernel, HALs, and vendor blobs |
| Android target | Android 9 / API 28 via LineageOS 16.0 | Android 9 / API 28, MIUI 11 Global | Same API level; source trees differ |
| CPU ABI | `armeabi-v7a,armeabi` only | `armeabi-v7a,armeabi` apps (`arm_binder64`) | 32-bit apps match; binder does not |
| Binder protocol | **7** initially (`CONFIG_ANDROID_BINDER_IPC_32BIT=y`) | **8** (64-bit-wide wire fields) | Hard gate; target protocol 8 on 32-bit ARM |
| Display layout | 720 × 1280, 16:9, 320 dpi | 720 × 1440, 18:9, 320 dpi | Resource overlays and 16:9 layout work |
| System storage | **2,048 MiB**, no separate vendor partition | 2,560 MiB system partition, **~2,395 MiB** written; separate vendor ~297 MiB | Trim and merge; never copy donor vendor |
| Firmware package | Stock Android 5.1.1 base; unofficial Android 9 build | Recovery ZIP **1,482,026,698 bytes**, build `V11.0.9.0.PCBMIXM` | Verify locally; no proprietary files in Git |
| Signing | Unofficial build uses test-keys | Xiaomi release keys and shared UIDs | Unresolved design gate before SystemUI/Settings |
| Role in this project | Hardware foundation and base OS | MIUI framework, services, SystemUI, apps, assets | Donor only supplies the MIUI platform |

### Why the primary donor is the Redmi 6A

- It is an official **Global MIUI 11 Android 9** build for `cactus`, matching the target API level and MIUI generation.
- Its applications are **32-bit ARM**, matching the J3 application width.
- Official firmware files are still served by Xiaomi's file server; HEAD checks on 2026-12-28 returned HTTP 200 with the expected byte sizes.
- The exact build has a public dump for file-list, build-property, boot-classpath, and certificate inspection.
- Its 720-pixel-wide 320 dpi display is close enough for resource scaling, even though the 18:9 vertical layout needs changes.

The full comparison, removal order, and size budget are in [docs/donor-audit.md](docs/donor-audit.md) and [docs/donor-research.md](docs/donor-research.md).

## Architecture

<p align="center">
  <img src="docs/assets/architecture.svg" alt="Five-layer port architecture: J3 hardware foundation, Android 9 base, binder protocol 8 boundary, MIUI 11 donor platform, and port glue with verification" width="100%">
</p>

The design baseline in [docs/architecture.md](docs/architecture.md) separates three kinds of work:

1. **J3 hardware foundation** — Samsung bootloader, 3.10.100 kernel and DTB, init scripts, HALs, vendor blobs, partition layout, RIL/modem, camera, audio, Wi-Fi, and sensors. These stay J3-owned and are never replaced with donor files.
2. **Android 9 base** — the pinned LineageOS 16.0 `j3xnlte` tree, built with the J3 kernel and vendor stack. It must boot, work, and pass the smoke tests before any MIUI code is added.
3. **MIUI 11 platform and port glue** — donor framework/services/SystemUI/apps, resource overlays, permissions, SELinux rules, signature handling, native compatibility, packaging, and verification.

The preferred integration path is **Option B**: start from a working LineageOS 16.0 J3 base and add MIUI framework, services, SystemUI, launcher, Settings, and apps layer by layer. A full donor system replacement is riskier and still needs the same gates. A theme pack over LineageOS is explicitly rejected as a final result.

## Key technical findings

These findings shape the whole plan. Each has a dedicated report with evidence and open questions.

### 1. The hardware brief needed a correction

SM-J320FN uses a **Spreadtrum SC9830I** SoC, a quad-core Cortex-A7 CPU, and a **Mali-400 MP** GPU. It is not an Exynos 3475 device and does not have a Mali-T720 GPU. The Exynos/Mali-T720 combination belongs to North American J3 (2016) variants. Using those trees or blobs would target the wrong hardware. See [docs/hardware.md](docs/hardware.md).

### 2. An Android 9 base exists, but it is a third-party starting point

An unofficial LineageOS 16.0 build for `j3xnlte` (Android 9, SDK 28) was published on 2026-12-21. Its author reports boot, display, audio, cameras, RIL, and Wi-Fi working, with Wi-Fi drops and GPS, LiveDisplay, and NFC on the SM-J320FN reported as not working. This project inspected the ZIP metadata remotely (446,448,623 bytes; 937.9 MiB of system data) but has **not** downloaded, flashed, or reproduced it. See [docs/android9-base.md](docs/android9-base.md).

### 3. Binder protocol 7 vs 8 is a hard integration gate

The J3 Android 9 base uses Linux 3.10.100 with binder **protocol 7** (32-bit wire fields). The Redmi 6A MIUI 11 donor uses 32-bit apps on a 32-bit ARM kernel, but binder **protocol 8** (64-bit-wide wire fields, sometimes misleadingly called "64-bit binder"). This is not a 64-bit CPU or kernel requirement, but every process and the kernel driver must agree on the protocol.

**Decision:** target protocol 8 on the J3's existing 32-bit ARM kernel and userspace **after** the protocol-7 base build gate. The J3 kernel 3.10.100 already has protocol-8 type definitions, but it lacks ARM 8-byte `get_user()` support, needs checks for 64-bit transaction sizes on 32-bit `size_t`, and needs a security review. Then add `TARGET_USES_64_BIT_BINDER := true`, clean-rebuild userspace, and test J3 prebuilt libraries that link `libbinder.so`.

**Fallback:** stay on protocol 7 and limit MIUI to donor Java/resource components without protocol-8 native binder code. Expect reduced completeness. Full evidence and validation steps are in [docs/binder-decision.md](docs/binder-decision.md).

### 4. The donor system is larger than the J3 system partition

The donor contains about **2,395 MiB** of system data plus about **297 MiB** of vendor data. The J3 has a single **2,048 MiB** system partition and no separate vendor partition. A direct copy cannot fit and cannot use the donor's vendor layout. The remote audit plans a trimmed, merged system at roughly **1,538–1,738 MiB** (estimate; must be replaced by a measured build) inside a 1,850 MiB planning ceiling if optional apps stay out. See [docs/donor-audit.md](docs/donor-audit.md).

### 5. Platform signatures and shared user IDs remain unresolved

MIUI privileged applications are signed with Xiaomi's platform certificate and use shared user IDs such as `android.uid.system`. The base build uses test-keys. A package with a different signature cannot share a UID or hold signature-level permissions. Re-signing changes identity; bypassing signature checks weakens security. This needs a documented, tested decision before SystemUI/Settings bring-up. See [docs/architecture.md](docs/architecture.md) and [docs/compatibility.md](docs/compatibility.md).

### 6. Legal limits control what can be shared

Original project work is Apache-2.0. MIUI, Xiaomi applications, firmware, and vendor blobs remain the property of their owners. Xiaomi's operating-system agreement restricts copying, modification, redistribution, and installation on non-Xiaomi devices without permission. Keep donor files out of this repository. Do not publish a ROM that contains Xiaomi components without permission. Read [NOTICE](NOTICE); it is not legal advice.

## Roadmap

<p align="center">
  <img src="docs/assets/roadmap.svg" alt="Roadmap: M1 Research baseline done; M2 Android 9 base current gate; M3 Donor audit remote done, local pending; M4 Core bring-up, M5 Apps and visuals, M6 Hardware and stability, and M7 Packaging are planned" width="100%">
</p>

| Milestone | Goal | Gate | Current state |
| --- | --- | --- | --- |
| **M1 — Research** | Correct the hardware facts, find the base, choose the donor, identify blockers | Documented baseline | **Baseline done**; on-device identity checks still pending |
| **M2 — Android 9 foundation** | Reproduce the pinned LineageOS 16.0 `j3xnlte` base; settle the binder strategy | Boots and works on the J3; binder strategy validated | Pins verified, scripts tested, **base build not run**; next milestone |
| **M3 — Donor audit and fit plan** | Lock the donor, extract locally, measure fit, review signatures and licences | Reviewed local extraction, collision report, signature report, measured budget, legal decision | Remote audit done; **local download and extraction pending** |
| **M4 — Core MIUI bring-up** | Add MIUI resources, framework, services, SystemUI, launcher, Settings | Stable boot to MIUI SystemUI/launcher and usable Settings | **Planned**; blocked by M2 and M3 gates |
| **M5 — Applications and visual assets** | Add MIUI apps, themes, fonts, sounds, 16:9 wallpapers and boot animation | Priority apps and assets demonstrated and listed | **Planned** |
| **M6 — Hardware, performance, stability** | Run and fix the full hardware suite on the port | No unknown critical failures; all known issues documented | Test suite prepared; **all tests NOT RUN** |
| **M7 — Packaging and release** | Asserted recovery ZIP, checksums, clean-flash and rollback tests, licence review | Tested, documented, legally clear release | **Planned**; no ROM exists |

**Immediate next actions, in order:**

1. Complete the P0 phone backup and safety gate in [docs/hardware-test-suite.md](docs/hardware-test-suite.md).
2. Reproduce the Android 9 base from the pinned manifest on a suitable host. Save the compile log, manifest snapshot, ROM SHA-256, and smoke-test results.
3. After the base gate, implement and test protocol-8 binder on the 3.10.100 kernel with J3 userspace, or document why it fails and approve the fallback.
4. Download and extract the Redmi 6A donor locally (outside Git), verify full hashes, and finish the collision, signature, resource, and measured-size reports.
5. Only then start MIUI framework and SystemUI integration.

The full checklist is in [TODO.md](TODO.md).

## Verification evidence

The repository does not ask you to trust claims. Each claim links to a report and saved evidence.

| Check | Result | Evidence |
| --- | --- | --- |
| Manifest syntax | **Pass** — 718 full-manifest projects + 9 overlay projects; all revisions are full commit SHAs; overlay matches the full manifest for all 9 paths | [docs/manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md) |
| Remote URL and pinned commit availability | **727/727 pass** — AOSP 418/418, GitHub 293/293, Gitea 7/7; every check succeeded on the first attempt; 718/718 full and 9/9 overlay reachable | [docs/manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md), [TSV](logs/manifest-verification-2026-12-28.tsv), [JSON](logs/manifest-verification-2026-12-28.json) |
| Requested kernel and vendor repositories | **Pass** — `kernel/samsung/sharkls`, `vendor/samsung/j3xnlte`, and `vendor/samsung/j3xlte` pinned commits equal both Gitea `HEAD` and `refs/heads/lineage-16.0` | [manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md), [Gitea refs log](logs/2026-12-28-gitea-refs.log) |
| Pinned subset sync | **7/7 pass** — seven small projects covering all three remotes and both recovered vendor trees synced; all checked-out commits match the manifest | [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md), [subset log](logs/2026-12-28-subset-sync.log) |
| Build script validation | **Pass on this VM as far as possible** — `bash -n`, ShellCheck 0.12.0, PowerShell 7.7.1 parse, fake-`wsl.exe` wrapper checks, and **7/7** offline host-check regression tests after the cleanup fixes | [docs/build-environment-validation-2026-12-28.md](docs/build-environment-validation-2026-12-28.md), [cleanup report](docs/cleanup-2026-12-28.md) |
| Build host prerequisites on this VM | **Expected fail (exit 1)** — missing `bc bison flex gperf lzop pngcrush schedtool xsltproc`, missing Python 2.7 `python`, and 8 GB free vs 250 GB required; warnings for 2 cores and 3 GiB RAM | [build-env log](logs/2026-12-28-build-env-validation.log) |
| Repository checks | **Pass** — manifest syntax, build configuration, SHA-256 verification (25 files), shell syntax, PowerShell syntax, and all relative Markdown/HTML links; no tracked ROM, image, APK, or vendor blob | [tools/check-repository.py](tools/check-repository.py), [checksums/SHA256SUMS](checksums/SHA256SUMS) |
| GitHub Actions | **Pass** — **3/3** jobs succeeded on merged `main` (run `52397167870`: static checks, Windows PowerShell syntax, all 727 pinned revisions); the pull-request run `52396834397` passed its 2 applicable jobs | [Actions log](logs/2026-12-28-github-actions.log), [workflow](.github/workflows/repository-checks.yml) |
| Donor firmware server | **Pass for remote metadata** — official `V11.0.9.0.PCBMIXM` recovery ZIP (1,482,026,698 bytes) and fastboot package (1,806,560,244 bytes), plus alternate `V11.0.8.0` recovery ZIP (1,470,203,743 bytes), returned HTTP 200 | [docs/donor-audit.md](docs/donor-audit.md) |
| Full base build and ROM | **Not run** | No ROM or ROM SHA-256 exists |
| Hardware tests | **Not run** — every row is NOT RUN | [docs/hardware-test-suite.md](docs/hardware-test-suite.md) |

### What could not be verified here

- A full `repo sync` and LineageOS 16.0 compile need a supported host (Ubuntu 18.04/20.04 or WSL2) with **8+ cores**, **16 GB+ RAM**, **250 GB+ free SSD**, **Python 2.7 as `python`**, and the LineageOS 16 packages. This VM is Ubuntu 24.04 with 2 cores, 3.8 GiB RAM, about 8 GiB free, no Python 2.7, and missing packages.
- Real Windows/WSL2 and Windows PowerShell 5.1 were not available. The wrapper was tested with PowerShell 7.7.1 and a fake `wsl.exe` on Linux.
- Donor firmware was not downloaded, hashed locally, extracted, or committed. Published MD5 values are not yet confirmed against a full local download.
- No physical SM-J320FN was available. No test on the phone has run.
- The live GitHub README page and Actions log pages were not reviewed in a browser here; the repository page and badge URLs were checked by HTTP, and workflow results were read through the GitHub API.

### How to verify the repository yourself

Run these from the repository root:

```bash
# 1. Check the pinned manifest syntax and overlay consistency.
python3 tools/verify-manifest-revisions.py --mode syntax

# 2. Verify every recorded SHA-256.
sha256sum -c checksums/SHA256SUMS

# 3. Run the offline build-script regression tests.
bash tools/test-build-script.sh

# 4. Run the fast repository check suite.
python3 tools/check-repository.py

# 5. Optional: verify all 718 + 9 remote pins (about 35 seconds with 8 workers).
python3 tools/verify-manifest-revisions.py --mode network --jobs 8 --timeout 45 --retries 2
```

The repository checks also run in [GitHub Actions](https://github.com/s10ehype/miui-j320fn/actions/workflows/repository-checks.yml): static checks on pushes and pull requests, Windows PowerShell parsing on `windows-latest`, and a scheduled/manual full revision-availability job.

## Documentation map

The full documentation index, suggested reading paths, and asset notes are in [docs/README.md](docs/README.md). Shortcuts to the most important documents:

| Document | What it answers |
| --- | --- |
| [docs/hardware.md](docs/hardware.md) | Correct SM-J320FN specs, original firmware, partition table, and on-device read-only commands |
| [docs/android9-base.md](docs/android9-base.md) | Android 9 base evidence, exact source revisions, kernel config, SELinux, and gaps |
| [docs/donor-research.md](docs/donor-research.md) | Xiaomi MIUI 11 Android 9 donor comparison, ABI/binder analysis, sizes, and licensing |
| [docs/donor-audit.md](docs/donor-audit.md) | Locked primary and alternate donor, package metadata, size budget, removal order, signing risk |
| [docs/binder-decision.md](docs/binder-decision.md) | Protocol 7 vs 8 investigation, target decision, fallback, and validation plan |
| [docs/architecture.md](docs/architecture.md) | Component ownership, boot flow, integration options, signatures, SELinux, and risks |
| [docs/porting-guide.md](docs/porting-guide.md) | Staged port plan, gates, tests, rollback, and recovery ZIP requirements |
| [docs/compatibility.md](docs/compatibility.md) | Three-status compatibility table and risk register; all port rows are **Not working** |
| [docs/build-guide.md](docs/build-guide.md) | Reproducible build plan, pinned sources, host requirements, and validation steps |
| [scripts/README.md](scripts/README.md) | Build script usage on Linux/WSL2 and Windows (WSL2 launcher) |
| [manifest/README.md](manifest/README.md) | Pinned LineageOS 16.0 base manifest and recovered vendor/common revisions |
| [docs/manifest-verification-2026-12-28.md](docs/manifest-verification-2026-12-28.md) | Complete 718-project and 9-project overlay URL/commit verification report |
| [docs/build-environment-validation-2026-12-28.md](docs/build-environment-validation-2026-12-28.md) | Tool requirements, host checks, script tests, exact errors, and wrapper limits |
| [docs/cleanup-2026-12-28.md](docs/cleanup-2026-12-28.md) | Cleanup audit, local archive record, bugs fixed, and follow-up check results |
| [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md) | Build-host limits, 7-project subset sync evidence, and logs |
| [docs/hardware-test-suite.md](docs/hardware-test-suite.md) | Repeatable SM-J320FN test suite and evidence template (all tests NOT RUN) |
| [checksums/README.md](checksums/README.md) | What `SHA256SUMS` covers and why no ROM checksum exists |
| [logs/README.md](logs/README.md) | Index of saved verification logs and how to read the legacy path prefix |
| [TODO.md](TODO.md) | Milestones, completed checks, gates, and next actions |

## Repository map

```text
.
├── README.md                     This landing page
├── LICENSE                       Apache-2.0 for original project work
├── NOTICE                        Trademarks, proprietary-file policy, licensing notes
├── TODO.md                       Milestones, gates, and immediate next actions
├── .github/workflows/            GitHub Actions checks
├── docs/                         Research, decisions, build guides, test suite
│   ├── assets/                   Concept illustrations and architecture/roadmap diagrams
│   └── README.md                 Documentation index and reading paths
├── manifest/                     Pinned LineageOS 16.0 manifest + local overlay
├── scripts/                      Linux/WSL2 build script and Windows/WSL2 wrapper
├── tools/                        Manifest, checksum, link, and build-script checks
├── checksums/                    SHA-256 records for inputs, scripts, logs, and reports
├── logs/                         Saved verification and build-attempt logs
├── device/                       Device and common trees (later: forks of pinned J3 trees)
├── kernel/                       Kernel changes and 3.10.100 notes
├── vendor/                       Local-only proprietary blobs; never committed
├── framework/                    MIUI framework/services integration work
├── system/                       System apps, overlays, fonts, sounds, assets
├── patches/                      Reviewed patches, one directory per upstream project
├── recovery/                     Recovery-flashable ZIP template and scripts
└── builds/                       Local build outputs only; never commit ROMs or images
```

**Never commit:** ROM ZIPs, images, APKs, JARs, native libraries, vendor blobs, donor extraction files, backups, or build output. Any tracked artifact matching those types is rejected by [tools/check-repository.py](tools/check-repository.py).

## Quick start and checks

### Check the host before building the Android 9 base

> [!NOTE]
> A full sync and build need a real machine. Native Windows cannot build Android 9; use WSL2 or Linux.

Minimum host target: **Ubuntu 18.04 or 20.04 x86_64** (or WSL2), **8+ CPU cores**, **16 GB+ RAM**, **250 GB+ free disk**, **Python 2.7 as `python`** for the LineageOS 16 build scripts, **Python 3** for `repo` and these tools, and the LineageOS 16 packages. A system JDK is not required because the pinned tree includes `prebuilts/jdk/jdk8` and `prebuilts/jdk/jdk9`.

```bash
# Linux or WSL2: check prerequisites only (no network, sync, or build).
bash scripts/build-base.sh --check-only

# Full sync and build. Uses ~/miui-j320fn-build by default.
bash scripts/build-base.sh

# Reuse an existing synced tree.
bash scripts/build-base.sh --skip-sync
```

```powershell
# Windows PowerShell: run the Linux script inside WSL2.
powershell -ExecutionPolicy Bypass -File .\scripts\build-base.ps1 -CheckOnly
powershell -ExecutionPolicy Bypass -File .\scripts\build-base.ps1
```

```bat
REM Windows Command Prompt
scripts\build-base.cmd -CheckOnly
scripts\build-base.cmd
```

The build script checks the host, syncs the pinned manifest, records a pinned manifest snapshot, runs `breakfast j3xnlte` and `mka bacon`, writes a SHA-256 file next to the ROM ZIP, and saves the log to `$BUILD_ROOT/logs/`. It does **not** flash a phone or install packages. See [scripts/README.md](scripts/README.md) and [docs/build-guide.md](docs/build-guide.md) for all options and the full package list.

## Hardware test suite

[docs/hardware-test-suite.md](docs/hardware-test-suite.md) gives exact `adb`, `dumpsys`, UI, and log steps for a physical SM-J320FN. Every test currently shows **NOT RUN**.

| Group | Tests |
| --- | --- |
| Safety and setup | Stop gate, verified Nandroid and raw EFS/modem backups, test restore, stock baseline, evidence folder |
| Hardware and features | **H-01 Display**, **H-02 Touchscreen**, **H-03 Brightness**, **H-04 Audio**, **H-05 Microphone**, **H-06 Camera**, **H-07 Wi-Fi**, **H-08 Bluetooth**, **H-09 SIM detection**, **H-10 Mobile network**, **H-11 Calls and SMS**, **H-12 Mobile data**, **H-13 GPS**, **H-14 Sensors**, **H-15 Internal storage**, **H-16 SD card**, **H-17 Charging**, **H-18 Battery reporting**, **H-19 NFC (if present)**, **H-20 FM radio (optional)** |
| Extended checks | **X-01** first boot, stability, reboot cycles, SELinux; **X-02** memory and performance on 1.5 GB RAM |

Rules: do not flash without a tested backup; record exact failures; redact serial numbers, IMEI, phone numbers, SSIDs, and accounts before sharing logs; a feature moves to **Working** only after repeated passing runs recorded with build ID, date, and evidence. See [docs/compatibility.md](docs/compatibility.md) for the three-status table.

## Project principles

- **Evidence before status.** Every completed claim has a report, log, or test record. Features without a recorded device test stay **Not working**.
- **Exact pins.** The base manifest uses full commit SHAs for every project. No mutable branch or tag is trusted silently.
- **No fabricated results.** Third-party claims are labelled as third-party. Checksums and logs are real.
- **Hardware stays J3.** The J3 kernel, boot ramdisk, HALs, vendor blobs, modem/NV partitions, and recovery are never replaced with donor parts.
- **Proprietary files stay out of Git.** Manifests, patches, tools, reports, and checksums belong here; ROMs, blobs, and donor dumps do not.
- **Authentic MIUI is the bar.** A launcher and theme pack over LineageOS does not meet the goal.
- **Safety first.** No flash without backups, exact device checks, a known build checksum, and a rollback path.

## Frequently asked questions

**Is there a ROM I can download or flash?**
No. No ROM has been built. `builds/` is empty on purpose. Any file claiming to be a release from this repository before a documented build, SHA-256, and test records exists is not from this project.

**Is this just a MIUI theme for LineageOS?**
No. The goal is to run MIUI 11's real framework, services, SystemUI, launcher, Settings, and stock apps. A theme pack is rejected as a final deliverable.

**Why not copy the Redmi 6A system image and flash it?**
Four hard reasons: binder protocol 7 vs 8, no separate vendor partition on the J3, about 2,395 MiB donor system data vs the 2,048 MiB J3 system partition, and Xiaomi release-key signatures/shared UIDs. Plus, the donor firmware cannot legally be redistributed without permission. See [docs/binder-decision.md](docs/binder-decision.md), [docs/architecture.md](docs/architecture.md), and [docs/donor-audit.md](docs/donor-audit.md).

**What can I run right now?**
The verification commands above. They need only Python 3 and standard shell tools. The build-host check needs Linux/WSL2 and reports missing packages instead of building.

**Why is the base LineageOS 16.0 and not something newer?**
An unofficial LineageOS 16.0 (Android 9) build already exists for `j3xnlte` with the J3 3.10.100 kernel and legacy HAL stack. MIUI 11 is an Android 9 generation system, so API 28 is the target.

## Licensing and disclaimer

Original project work (documentation, scripts, patches, and tools) is licensed under the **Apache License 2.0** — see [LICENSE](LICENSE). Third-party open-source projects keep their own licences. MIUI, Xiaomi, Redmi, Samsung, Galaxy, Android, LineageOS, and TWRP are trademarks of their respective owners.

This repository does **not** contain Xiaomi MIUI system images, applications, framework files, resources, Samsung stock firmware, vendor blobs, or donor extraction files. Xiaomi's operating-system agreement restricts copying, modification, redistribution, and installation on non-Xiaomi devices without permission. Read [NOTICE](NOTICE) for the full summary and sources; it is not legal advice. Do not publish a ROM containing Xiaomi proprietary files without permission from Xiaomi and any other rightsholders.

<p align="center">
  <sub>Independent research project · Research review: 2026-12-28 · No ROM exists · <a href="TODO.md">TODO</a> · <a href="docs/README.md">Docs</a> · <a href="NOTICE">Legal</a></sub>
</p>
