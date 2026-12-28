# Documentation index

Research checked: **2026-12-28**. This is the full index for the repository. Start with the [root README](../README.md) for the project overview and current status.

> **No ROM exists.** Every hardware test and port feature is **NOT RUN** or **Not working** until a real SM-J320FN test record says otherwise.

## Reading paths

| If you want to... | Read in this order |
| --- | --- |
| Understand the project quickly | [Root README](../README.md) → [Hardware](hardware.md) → [Architecture](architecture.md) → [Compatibility](compatibility.md) → [TODO](../TODO.md) |
| Reproduce or review the base build | [Build guide](build-guide.md) → [Scripts README](../scripts/README.md) → [Manifest README](../manifest/README.md) → [Manifest verification](manifest-verification-2026-12-28.md) → [Build environment validation](build-environment-validation-2026-12-28.md) → [Build attempt](build-attempt-2026-12-28.md) |
| Review the MIUI integration plan | [Donor research](donor-research.md) → [Donor audit](donor-audit.md) → [Binder decision](binder-decision.md) → [Architecture](architecture.md) → [Porting guide](porting-guide.md) |
| Prepare a hardware test session | [Hardware test suite](hardware-test-suite.md) → [Compatibility](compatibility.md) → [Hardware](hardware.md) |
| Check licences and reuse limits | [NOTICE](../NOTICE) → [LICENSE](../LICENSE) → [Donor audit](donor-audit.md) section 7 |
| See supported vs missing work | [Root README status table](../README.md#project-status) → [TODO](../TODO.md) → [Root README verification evidence](../README.md#verification-evidence) |

## Document map

### Device, base, and design

| Document | Purpose | Evidence state |
| --- | --- | --- |
| [hardware.md](hardware.md) | Corrected SM-J320FN specifications, original firmware, partition table, and read-only on-device checks | Documentary and source-tree evidence; no device tested |
| [android9-base.md](android9-base.md) | Android 9 base evidence, source commits, artifact metadata, kernel config, SELinux, and known gaps | Third-party build reports and remote metadata; not reproduced here |
| [architecture.md](architecture.md) | Component ownership, boot flow, integration options, binder/signatures/SELinux/display design | Design baseline; nothing after the base is implemented |
| [porting-guide.md](porting-guide.md) | Staged port plan, gates, tests, rollback, and recovery ZIP requirements | Plan only |
| [compatibility.md](compatibility.md) | Three-status compatibility table and risk register | Every port feature is **Not working** |
| [binder-decision.md](binder-decision.md) | Protocol 7 vs 8 investigation, engineering decision, fallback, and validation plan | Decision recorded; implementation and tests pending |
| [donor-research.md](donor-research.md) | Xiaomi MIUI 11 Android 9 donor comparison, ABI/binder analysis, sizes, and licensing | Comparison complete; local extraction pending |
| [donor-audit.md](donor-audit.md) | Primary/alternate donor, package and metadata checks, size budget, removal order, signing risk, sources | Remote audit complete; local hash/extraction pending |

### Build, manifests, and verification

| Document | Purpose | Evidence state |
| --- | --- | --- |
| [build-guide.md](build-guide.md) | Reproducible build steps, host packages, pinned sources, known gaps, and validation | Plan and validation notes; full build not run on a capable host |
| [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md) | Full 718-project and 9-project overlay syntax and remote commit verification | **727/727 checks passed** on 2026-12-28 |
| [build-environment-validation-2026-12-28.md](build-environment-validation-2026-12-28.md) | Corrected host requirements, script and wrapper tests, resolved issues, exact host errors | Offline checks pass; real host check-only fails as expected |
| [cleanup-2026-12-28.md](cleanup-2026-12-28.md) | Follow-up repository cleanup, local archive record, bug fixes, and post-change checks | Archive local and verified; fixes tested offline; no ROM build |
| [build-attempt-2026-12-28.md](build-attempt-2026-12-28.md) | VM limits, 7-project subset sync evidence, logs, and checksum scope | Subset 7/7 matched; full sync/build not run |
| [manifest/README.md](../manifest/README.md) | Pinned manifest and overlay layout, project counts, recovered vendor/common revisions | All pins verified remotely |
| [scripts/README.md](../scripts/README.md) | Build script options, host requirements, Windows/WSL2 wrapper, and safety limits | Scripts validated; no full build |
| [checksums/README.md](../checksums/README.md) | What `SHA256SUMS` covers and why no ROM checksum exists | 25 checksummed files pass |
| [logs/README.md](../logs/README.md) | Index of saved logs and notes on legacy path prefixes | Raw evidence files |

### Testing, roadmap, and legal

| Document | Purpose | Evidence state |
| --- | --- | --- |
| [hardware-test-suite.md](hardware-test-suite.md) | Safety gate, `adb` setup, H-01–H-20 and X-01/X-02 tests, evidence template, result table | Prepared; **all tests NOT RUN** |
| [TODO.md](../TODO.md) | Milestones, gates, completed checks, and immediate next actions | Current project plan |
| [NOTICE](../NOTICE) | Trademarks, proprietary-file policy, Xiaomi terms summary, third-party licences | Checked 2026-12-28; not legal advice |
| [LICENSE](../LICENSE) | Apache License 2.0 for original project work | Reference licence text |

## Assets

All graphics in `docs/assets/` are original vector illustrations for this project. They are concept art, not screenshots or product photos, and they do not show a working port.

| Asset | Used for |
| --- | --- |
| [hero.svg](assets/hero.svg) | README banner: project name, target device, concept phone, and chip |
| [device-and-donor.svg](assets/device-and-donor.svg) | Illustrative target-vs-donor comparison |
| [architecture.svg](assets/architecture.svg) | Five-layer port architecture and gates |
| [roadmap.svg](assets/roadmap.svg) | Seven milestones with honest current statuses |

## Evidence rules used in these documents

- **Verified** — checked directly from source trees, official servers, remote package metadata, or a command run for this project.
- **Published** — stated by a third-party source (XDA, firmware archive, TrebleDroid, GSMArena, Xiaomi FAQ). Not our test.
- **Estimate** — a planning number derived from measurements. It must be replaced by a real measurement.
- **Unknown / NOT RUN** — needs local extraction, a build, or a physical phone test.

Dates in document names are capture dates. Saved logs are raw evidence from those dates. The repository was flattened after those logs were captured, so raw logs can show the old `MIUI11-J320FN/` prefix; current commands and links use the root layout. See [logs/README.md](../logs/README.md).

## Next milestone

**Milestone 2 — reproduce the Android 9 base build** on a supported host. See the [root README quick start](../README.md#quick-start-and-checks) and [TODO.md](../TODO.md).
