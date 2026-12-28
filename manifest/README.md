# Pinned Android 9 base manifests

Research checked: **2026-12-28**.

These files pin the public LineageOS 16.0 `j3xnlte` base sources for the Samsung Galaxy J3 (2016) SM-J320FN. They contain source revisions only. No ROM, binary, or proprietary file is stored here.

| File | Purpose |
| --- | --- |
| [lineage-16.0-j3xnlte-pinned.xml](lineage-16.0-j3xnlte-pinned.xml) | Standalone manifest for the whole Android 9 tree. 718 projects, every project revision is a full commit SHA. |
| [local_manifest.xml](local_manifest.xml) | Overlay with the J3 trees and two extra dependencies, each pinned by SHA. Use with the LineageOS `lineage-16.0` base manifest. |

Gitea project names in both manifests include the `.git` suffix (for example `android_vendor_sprd.git`). A real `repo sync` test on 2026-12-28 showed that Gitea smart HTTP fails without it.

## Recovered missing revisions

The device and common trees named `djeman/android_vendor_samsung_common`, `djeman/android_vendor_sprd`, and `djeman/android_kernel_samsung_sharkls` at branch `lineage-16.0`. On 2026-12-28 those branches were not available on GitHub (the vendor SPRD repository was blocked, and the others showed only `cm-14.1`). The base builder's Gitea organisation hosts all of them. The manifests use the Gitea repositories and pin these commits:

| Local path | Repository | Branch head inspected | Commit |
| --- | --- | --- | --- |
| `device/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_device_samsung_j3xnlte | `lineage-16.0` | `eab7b6a967c9162fe9cbcfd9258194d0c8f96a65` |
| `device/samsung/sharkls-common` | https://git.pawlick.ing/kangenterprises/android_device_samsung_sharkls-common | `lineage-16.0` | `92dbe4b904aaba96d6d699461ed1dd5b37c39fdc` |
| `vendor/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xnlte | `lineage-16.0` | `ad737a03772930d10658c6d8d91220c5be62dc8d` |
| `vendor/samsung/j3xlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xlte | `lineage-16.0` | `fc867562174ba7a7002915642e29ed56c8dd9b88` |
| `vendor/samsung/common` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_common | `lineage-16.0` | `6435ca544200336366d66076318c3ecc37161944` |
| `vendor/sprd` | https://git.pawlick.ing/kangenterprises/android_vendor_sprd | `lineage-16.0` | `26ffdee7c6c5e267d77493ab0c11cfd37355a955` |
| `kernel/samsung/sharkls` | https://git.pawlick.ing/kangenterprises/android_kernel_samsung_sharkls | `lineage-16.0` | `6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4` |
| `hardware/samsung` | https://github.com/LineageOS/android_hardware_samsung | `lineage-16.0` | `871d3f4777603ff6c33a021fc38c9b2265c54f83` |
| `external/sony/boringssl-compat` | https://github.com/LineageOS/android_external_sony_boringssl-compat | `lineage-16.0` | `a6bd2c1296d9a27db4406805b9e6cc9e06a83229` |

`vendor/samsung/common` and `vendor/sprd` contain proprietary or vendor binaries/sources, including `external/stlport/libstlport.so`. The manifests only point to them. Always keep those trees and any build output out of Git.

The full manifest also pins the LineageOS platform manifest snapshot `LineageOS/android` at `0f7ff07226e8cacdaacda59f6bedadf497e85afa` (2026-12-18). AOSP projects use commit SHAs peeled from the immutable `refs/tags/android-9.0.0_r46` tag. All remote URLs are absolute, so the file can be used as a standalone manifest.

## Use the fully pinned manifest

From a published copy of this repository (or a local clone):

```bash
repo init -u <URL_OF_THIS_REPOSITORY> -b <BRANCH> \
  -m manifest/lineage-16.0-j3xnlte-pinned.xml
repo sync -c -j"$(nproc)" --force-sync --no-clone-bundle --no-tags
```

For a local clone whose branch is `main`, replace `-u` with `file:///path/to/miui11-j320fn-repo` and `<BRANCH>` with `main`. This `file://` plus `-m` path form was tested on 2026-12-28 with a temporary manifest repository.

Then follow [the build guide](../docs/build-guide.md). A full `repo sync` and a ROM build have **not** been run by this project. A 7-project subset synced successfully; see [docs/build-attempt-2026-12-28.md](../docs/build-attempt-2026-12-28.md).

## Use the local overlay

```bash
repo init -u https://github.com/LineageOS/android.git -b lineage-16.0
mkdir -p .repo/local_manifests
cp manifest/local_manifest.xml .repo/local_manifests/j3xnlte.xml
repo sync -c -j"$(nproc)" --force-sync --no-clone-bundle --no-tags
```

This overlay pins the nine J3/dependency projects. The other LineageOS projects follow the `lineage-16.0` base branch until you lock them:

```bash
repo manifest -r -o manifest-pinned.xml
```

## Verify every pinned URL and commit without cloning

Run the manifest verifier from the repository root:

```bash
python3 tools/verify-manifest-revisions.py --mode syntax
python3 tools/verify-manifest-revisions.py --mode network --jobs 8 --timeout 45 --retries 2
```

The network mode uses a tree-less, depth-1 exact commit fetch (`--filter=tree:0`) for every project and deletes the temporary repository afterwards. It does not download source files. The result is in [docs/manifest-verification-2026-12-28.md](../docs/manifest-verification-2026-12-28.md).

## Verify a small pinned subset

```bash
bash tools/verify-pinned-subset.sh
```

This downloads `repo` 2.75 to `/tmp`, creates a temporary manifest repository, runs `repo sync --depth=1` for 7 small projects, and checks that each checked-out `HEAD` equals the pinned SHA. It covers the three remotes and both recovered vendor trees. It does not compile anything.

## What was verified

- `repo` 2.75 parsed the full manifest successfully and listed 718 projects.
- All 718 paths are unique, and all 718 revisions are 40-character commit SHAs.
- Every mutable branch selected for the full manifest was resolved with `git ls-remote` (702 branch/tag refs, including AOSP tag peel); the nine J3/dependency commits were confirmed present on their remotes.
- The nine-project local overlay was merged by `repo manifest` without path conflicts.
- **Full remote verification on 2026-12-28:** all **718/718** full-manifest projects (AOSP 418, GitHub 293, Gitea 7) and **9/9** overlay projects were reachable at their exact pinned commits. All 727 checks passed on the first attempt; no inaccessible repository, deleted project, or invalid revision was found. See [docs/manifest-verification-2026-12-28.md](../docs/manifest-verification-2026-12-28.md) and [logs/manifest-verification-2026-12-28.tsv](../logs/manifest-verification-2026-12-28.tsv).
- The specifically requested repositories `kernel/samsung/sharkls`, `vendor/samsung/j3xnlte`, and `vendor/samsung/j3xlte` are available, and each pinned commit is both `HEAD` and the `lineage-16.0` tip on Gitea.
- A real `repo sync` of 7 pinned projects succeeded on 2026-12-28, and all 7 checked-out commits matched their pinned SHAs. See [logs/2026-12-28-subset-sync.log](../logs/2026-12-28-subset-sync.log). The test caught and fixed the missing `.git` suffix on Gitea URLs.
- No full source sync, compile, flash, or device test was run. The source build remains unverified; see the [build attempt](../docs/build-attempt-2026-12-28.md) and [build-environment validation](../docs/build-environment-validation-2026-12-28.md).
