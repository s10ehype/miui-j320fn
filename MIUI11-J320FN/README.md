# MIUI11-J320FN

Research and development repository for a **genuine MIUI 11 port on Android 9** for the Samsung Galaxy J3 (2016), model **SM-J320FN** (codename `j3xnlte`).

> **Status: research milestone only. No ROM has been built, flashed, or tested.**
> Nothing in `builds/` is flashable. Do not flash an untested image to a phone that holds data you need.

Research checked: **2026-12-28**.

**Build attempt (2026-12-28):** a full LineageOS 16.0 sync/build could not run on the Freebuff VM. Limits: 7.8 GiB free on `/workspace`, 8.7 GiB on the root overlay, 3.8 GiB RAM, 2 cores, no JDK, and a 5 minute command limit. `repo` 2.75 synced 7 of 718 pinned projects, and all 7 checked-out commits match the manifest. **No ROM or ROM checksum exists.** See [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md).

## Key findings

1. **The hardware brief needs a correction.** SM-J320FN uses a **Spreadtrum SC9830I** SoC, a quad-core Cortex-A7 CPU, and a **Mali-400 MP** GPU. It is not an Exynos 3475 device and it does not have a Mali-T720 GPU. The Exynos 3475 / Mali-T720 hardware belongs to North American J3 (2016) variants. See [docs/hardware.md](docs/hardware.md).
2. **An Android 9 base exists for this model.** An unofficial LineageOS 16.0 build for `j3xnlte` (Android 9, SDK 28) was published on 2026-12-21. Its author reports that it boots and that display, audio, cameras, RIL, and Wi-Fi work. GPS, LiveDisplay, and NFC on the SM-J320FN are reported as not working. These are third-party reports; this project has not reproduced them. See [docs/android9-base.md](docs/android9-base.md).
3. **Android 9 is feasible, but MIUI 11 integration has hard blockers.** The Android 9 base uses a Linux **3.10.100** kernel with the legacy **32-bit binder** interface. The best MIUI 11 Android 9 donors (Redmi 6A, Redmi 7A, Redmi 8A, Redmi 6) use a 32-bit app environment with a **64-bit binder**. Donor native libraries and services cannot talk to a 32-bit-binder kernel unchanged.
4. **The MIUI 11 donor system is larger than the J3 system partition.** The Redmi 6A MIUI 11 package contains about **2,395 MiB** of system data plus **297 MiB** of vendor data. The J3 system partition is **2,048 MiB**, and there is no separate vendor partition. Trimming, or a very risky repartition, is required. See [docs/donor-research.md](docs/donor-research.md) and [docs/android9-base.md](docs/android9-base.md).
5. **System app signatures are a second major barrier.** Xiaomi system apps use Xiaomi's platform signing key and shared user IDs. A port signed with different platform keys cannot simply install them as privileged system apps. Re-signing or disabling signature checks changes MIUI behavior and security. This must be solved before a "genuine" result is claimed.
6. **Primary donor choice: Redmi 6A (`cactus`), MIUI 11 Global V11.0.9.0.PCBMIXM, Android 9.** It matches the needed 32-bit ARM application environment and Pie API level. Redmi 7A (`pine`), Redmi 8A (`olivelite`), and Redmi 6 (`cereus`) are alternates.

## What this project does not claim

- No build, boot, call, camera, Wi-Fi, or other hardware test has been done by this project.
- No third-party XDA or firmware claim is treated as our own test result.
- No proprietary Xiaomi, Samsung, or Qualcomm/Spreadtrum firmware is stored in this repository.
- MIUI integration is **not** a theme pack over LineageOS. A theme pack would not meet the goal.

## Documentation

| Document | Purpose |
| --- | --- |
| [docs/hardware.md](docs/hardware.md) | Corrected SM-J320FN specifications, evidence, and on-device verification commands |
| [docs/donor-research.md](docs/donor-research.md) | Xiaomi MIUI 11 Android 9 donor comparison, ABI/binder analysis, sizes, licensing |
| [docs/android9-base.md](docs/android9-base.md) | Android 9 base evidence, source commits, kernel, partitions, SELinux, gaps |
| [docs/architecture.md](docs/architecture.md) | Component ownership, boot flow, framework integration options, signature and SELinux design |
| [docs/porting-guide.md](docs/porting-guide.md) | Staged port plan, gates, tests, rollback, recovery ZIP requirements |
| [docs/compatibility.md](docs/compatibility.md) | Three-status compatibility table and risk register |
| [docs/build-guide.md](docs/build-guide.md) | Reproducible build plan, pinned sources, known gaps, validation |
| [scripts/README.md](scripts/README.md) | Build script usage on Linux/WSL2 and Windows (WSL2 launcher) |
| [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md) | Build-host limits, pinned-subset sync evidence, logs, and checksum status |
| [manifest/README.md](manifest/README.md) | Pinned LineageOS 16.0 base manifests and recovered vendor/common revisions |
| [checksums/README.md](checksums/README.md) | SHA-256 records for manifests and verification logs (no ROM exists) |
| [TODO.md](TODO.md) | Milestones and next actions |

## Repository layout

```text
MIUI11-J320FN/
├── README.md
├── LICENSE
├── NOTICE
├── TODO.md
├── docs/
│   ├── hardware.md
│   ├── donor-research.md
│   ├── android9-base.md
│   ├── architecture.md
│   ├── porting-guide.md
│   ├── compatibility.md
│   └── build-guide.md
├── manifest/     Pinned base manifest and local overlay (source revisions only)
├── logs/         Saved build-attempt environment log and pinned-subset sync log
├── checksums/    SHA-256 checksums for manifests, logs, and verification files
├── device/       Device and common trees (later: forks of the pinned J3 trees)
├── kernel/       Kernel changes and build notes (later: 3.10.100 work)
├── vendor/       Local-only proprietary blobs; never committed
├── framework/    MIUI framework / services integration work and patches
├── system/       System app, overlay, font, sound, and asset staging
├── patches/      Reviewed patches, one directory per upstream project
├── tools/        Verification, audit, and packaging tools (pinned-subset sync check included)
├── scripts/      Build scripts (WSL2/Linux build-base.sh; Windows build-base.ps1 and .cmd)
├── recovery/     Recovery-flashable ZIP template and scripts (no build present)
└── builds/       Local build outputs only; never commit ROMs or images
```

## Current milestone

**Milestone 1 (research) has a documented baseline.** It is not a green light to flash anything.

The missing base dependencies are recovered and a pinned LineageOS 16.0 manifest is prepared in [manifest/](manifest/README.md). A build script for Linux/WSL2 and a Windows/WSL2 launcher are ready in [scripts/](scripts/README.md). The base build is not reproduced: this VM lacks disk, RAM, CPU, and JDK. The host limits and a successful 7-project subset sync are recorded in [docs/build-attempt-2026-12-28.md](docs/build-attempt-2026-12-28.md). Before any MIUI work, the project still needs a reproducible Android 9 base build and a decision on the binder-width barrier. See [TODO.md](TODO.md).

## Licensing in one paragraph

Original project work is under Apache-2.0 (see [LICENSE](LICENSE)). MIUI, Xiaomi system applications, firmware, and vendor blobs remain the property of their owners. Xiaomi's operating-system agreement grants a personal, non-commercial licence and restricts copying, modification, redistribution, and installation on non-Xiaomi devices without Xiaomi's permission. Keep donor files out of this repository. Do not publish a ROM that contains Xiaomi components without permission. Read [NOTICE](NOTICE); it is not legal advice.
