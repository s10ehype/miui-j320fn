# Build attempt — 2026-12-28

## Result

**The LineageOS 16.0 `j3xnlte` base build was not reproduced.** No ROM ZIP exists, and there is no ROM checksum. Do not present these logs as a successful build.

A full sync and compile cannot run on this project's Freebuff VM. The VM has too little disk, RAM, and CPU, no JDK, and a 5-minute limit for each terminal command. Instead, a small pinned subset was synced with the real `repo` tool and checked commit by commit.

| Item | Status |
| --- | --- |
| Full `repo sync` (718 projects) | **Not run** — disk and time limits |
| Compile (`breakfast j3xnlte`, `mka bacon`) | **Not run** — no JDK, no Android build packages, 2 cores, 3.8 GiB RAM, command time limit |
| 7-project pinned subset sync | **Passed** — 7/7 checked-out commits equal the pinned SHAs |
| ROM ZIP | **Does not exist**; no ROM SHA-256 exists |
| Evidence checksums | Stored in [checksums/SHA256SUMS](../checksums/SHA256SUMS) |

## Exact host limits

Measured on 2026-12-28 on the Freebuff VM. The full output is in [logs/2026-12-28-build-attempt.log](../logs/2026-12-28-build-attempt.log).

| Limit | Observed | Reference minimum in [build-guide.md](build-guide.md) | Effect |
| --- | --- | --- | --- |
| Free disk | **7.8 GiB** on `/workspace`; **8.7 GiB** on the `/` overlay where `/tmp` lives | 250 GB free SSD | Full source plus `out/` cannot fit. The 7-project subset already uses 531 MiB. |
| RAM | **3.8 GiB** total, **0 B** swap | 16 GB | Java/Soong out-of-memory risk. Compile not attempted. |
| CPU | **2 cores** | 8 cores | Build would be very slow. Compile not attempted. |
| JDK | `java` and `javac` **missing** | JDK required by the pinned tree | `breakfast`/`mka` cannot run. |
| `repo` tool | **Missing** system-wide; launcher 2.75 downloaded to `/tmp` for this test | `repo` | `repo init` and the subset sync worked. |
| OS | Ubuntu **24.04.5 LTS** | Ubuntu 18.04 or 20.04 recommended for this old tree | Toolchain compatibility is unknown. |
| Command time limit | **300 seconds** per terminal command | Full build takes hours | A full build cannot run in one command. |
| Network | GitHub and Gitea reachable | Stable broadband | Subset sync succeeded. |

**Main limit: free disk.** The workspace has 7.8 GiB free and the root overlay has 8.7 GiB free. Both are far below the 250 GB reference minimum. A full LineageOS 16 tree plus build output would fill the disk long before compiling. A full `repo sync` was therefore not started.

## Pinned subset sync

The subset covers all three remotes (`gitea`, `github`, `aosp`) and both recovered vendor trees. It was synced with `repo` 2.75 and `--depth=1`:

```bash
repo sync -c -j2 --no-clone-bundle --no-tags --force-sync -d \
  device/samsung/j3xnlte \
  device/samsung/sharkls-common \
  vendor/samsung/common \
  vendor/sprd \
  hardware/samsung \
  external/sony/boringssl-compat \
  external/avb
```

| Path | Remote | Pinned commit | Checked-out commit |
| --- | --- | --- | --- |
| `device/samsung/j3xnlte` | Gitea | `eab7b6a967c9162fe9cbcfd9258194d0c8f96a65` | Match |
| `device/samsung/sharkls-common` | Gitea | `92dbe4b904aaba96d6d699461ed1dd5b37c39fdc` | Match |
| `vendor/samsung/common` | Gitea (recovered) | `6435ca544200336366d66076318c3ecc37161944` | Match |
| `vendor/sprd` | Gitea (recovered) | `26ffdee7c6c5e267d77493ab0c11cfd37355a955` | Match |
| `hardware/samsung` | GitHub | `871d3f4777603ff6c33a021fc38c9b2265c54f83` | Match |
| `external/sony/boringssl-compat` | GitHub | `a6bd2c1296d9a27db4406805b9e6cc9e06a83229` | Match |
| `external/avb` | AOSP | `791f6c3648dd9cea987376375592217b81898dd3` | Match |

Result: **7/7 revisions match**. Disk use for this subset is **531 MiB** for 7 of 718 projects, including `.repo` metadata. The other 711 projects, including the kernel and main platform trees, were not fetched.

### Finding fixed by the real sync

The first `repo sync` attempt failed on the Gitea remote. Gitea returned an invalid smart-HTTP response when the repository URL had no `.git` suffix. Both manifests now use `.git` at the end of each Gitea project name, for example `android_vendor_sprd.git`. The retry succeeded.

## Evidence and checksums

- [logs/2026-12-28-build-attempt.log](../logs/2026-12-28-build-attempt.log) — environment snapshot and command results.
- [logs/2026-12-28-subset-sync.log](../logs/2026-12-28-subset-sync.log) — full subset sync log, including the manifest SHA-256 and 7/7 commit checks.
- [tools/verify-pinned-subset.sh](../tools/verify-pinned-subset.sh) — repeatable subset check. Run it from the repository root:
  ```bash
  bash tools/verify-pinned-subset.sh
  ```
- [checksums/SHA256SUMS](../checksums/SHA256SUMS) — SHA-256 hashes for the manifests, logs, report, and script. Verify from the repository root:
  ```bash
  sha256sum -c checksums/SHA256SUMS
  ```

No ROM ZIP was built. **There is no ROM checksum.** The checksum file covers only source-verification records.

## Next steps on a real build host

1. Use a host that meets the minimums in [build-guide.md](build-guide.md): 8+ cores, 16 GB+ RAM, 250 GB+ free SSD, a supported JDK, and `repo`.
2. Sync the full manifest, then run `source build/envsetup.sh`, `breakfast j3xnlte`, and `mka bacon`.
3. Record the real compile log, the exact ROM ZIP name, `repo manifest -r`, and the ROM ZIP SHA-256.
4. Flash only on a backed-up test phone. Fill in [compatibility.md](compatibility.md) with measured results.
5. Do not mark the base build as reproduced until those steps succeed. This subset sync does not prove that the full tree compiles.
