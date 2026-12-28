# Manifest and remote verification — 2026-12-28

## Result

**Passed.** Every project in the pinned full manifest and local overlay is reachable at its exact pinned commit.

| Check | Result |
| --- | --- |
| Full manifest syntax | **Pass** — 718 projects, 718 unique paths |
| Full manifest URL and SHA format | **Pass** — all URLs use HTTPS; all revisions are 40-character lowercase commit SHAs |
| Full manifest exact-commit checks | **Pass — 718/718** (AOSP 418/418, GitHub 293/293, Gitea 7/7) |
| Local overlay syntax | **Pass** — 9 projects |
| Local overlay matches full manifest | **Pass** — same name, URL, and revision for all 9 paths |
| Local overlay exact-commit checks | **Pass — 9/9** (Gitea 7/7, GitHub 2/2) |
| Inaccessible repositories | **None found** |
| Deleted projects | **None found** |
| Invalid or missing pinned revisions | **None found** |
| Manifest changes made | **None** — no commit, URL, or revision was replaced |

All 727 network checks (718 full-manifest entries plus the 9 overlay entries) succeeded on the first attempt. The slowest check took 3.3 seconds. The network run took about 35 seconds with 8 workers.

This proves that each URL is reachable and each pinned commit exists on its remote. It does **not** prove that the full tree compiles. A full `repo sync` and ROM build were still not possible on this VM; see [build-environment-validation-2026-12-28.md](build-environment-validation-2026-12-28.md).

## How the check works

The verifier is [tools/verify-manifest-revisions.py](../tools/verify-manifest-revisions.py). It has two modes:

- `--mode syntax` (offline): parses both XML manifests, resolves each project URL from its `<remote>` and `<default>`, checks that every revision is a full SHA, checks unique paths, and compares the overlay with the full manifest.
- `--mode network`: runs every syntax check, then asks each remote for the exact commit with:

  ```text
  git fetch --depth=1 --no-tags --filter=tree:0 <project-url> <pinned-sha>
  ```

  A tree-less fetch downloads only the commit object, not source files or file trees. The tool rejects the result unless `git cat-file -e <sha>^{commit}` confirms the commit object. Each check uses a temporary empty repository and is deleted afterwards. It does not clone or checkout the project.

Commands run on 2026-12-28:

```bash
python3 tools/verify-manifest-revisions.py --mode syntax

python3 tools/verify-manifest-revisions.py --mode network --jobs 8 --timeout 45 --retries 2 \
  --report-json logs/manifest-verification-2026-12-28.json \
  --report-tsv logs/manifest-verification-2026-12-28.tsv
```

Exit status was `0` for both commands.

## Full manifest

- File: [manifest/lineage-16.0-j3xnlte-pinned.xml](../manifest/lineage-16.0-j3xnlte-pinned.xml)
- SHA-256: `8ca48f20b515cc20213ada939b9b4f8b1e28c8ae78d802a5574c176ecfbba61d`
- Projects: **718**
- Platform snapshot: `LineageOS/android` at `0f7ff07226e8cacdaacda59f6bedadf497e85afa`

| Remote | Fetch URL | Projects | Exact-commit result |
| --- | --- | ---: | --- |
| `aosp` | `https://android.googlesource.com` | 418 | 418/418 reachable |
| `github` | `https://github.com` | 293 | 293/293 reachable |
| `gitea` | `https://git.pawlick.ing/kangenterprises` | 7 | 7/7 reachable |
| **Total** | | **718** | **718/718 reachable** |

All 718 project paths are unique. All 718 revisions are full 40-character SHAs. All 7 Gitea project names end in `.git`, which the earlier real sync test showed is required for Gitea smart HTTP.

The complete list of 718 results is in [logs/manifest-verification-2026-12-28.tsv](../logs/manifest-verification-2026-12-28.tsv) and [logs/manifest-verification-2026-12-28.json](../logs/manifest-verification-2026-12-28.json). Each row includes path, project name, remote, URL, revision, status, attempts, elapsed time, and error text (empty on success).

## Local overlay

- File: [manifest/local_manifest.xml](../manifest/local_manifest.xml)
- Projects: **9**

| Local path | Remote | Pinned commit | Result |
| --- | --- | --- | --- |
| `device/samsung/j3xnlte` | Gitea | `eab7b6a967c9162fe9cbcfd9258194d0c8f96a65` | Reachable |
| `device/samsung/sharkls-common` | Gitea | `92dbe4b904aaba96d6d699461ed1dd5b37c39fdc` | Reachable |
| `kernel/samsung/sharkls` | Gitea | `6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4` | Reachable |
| `vendor/samsung/j3xnlte` | Gitea | `ad737a03772930d10658c6d8d91220c5be62dc8d` | Reachable |
| `vendor/samsung/j3xlte` | Gitea | `fc867562174ba7a7002915642e29ed56c8dd9b88` | Reachable |
| `vendor/samsung/common` | Gitea | `6435ca544200336366d66076318c3ecc37161944` | Reachable |
| `vendor/sprd` | Gitea | `26ffdee7c6c5e267d77493ab0c11cfd37355a955` | Reachable |
| `hardware/samsung` | GitHub | `871d3f4777603ff6c33a021fc38c9b2265c54f83` | Reachable |
| `external/sony/boringssl-compat` | GitHub | `a6bd2c1296d9a27db4406805b9e6cc9e06a83229` | Reachable |

The overlay rows use the `github` remote from the full manifest for the two projects that omit a `remote` attribute. Every overlay path, name, URL, and revision equals the corresponding full-manifest entry.

## Specifically requested projects

| Path | Repository URL | Pinned commit | Remote `HEAD` | Remote `refs/heads/lineage-16.0` | Exact fetch |
| --- | --- | --- | --- | --- | --- |
| `kernel/samsung/sharkls` | https://git.pawlick.ing/kangenterprises/android_kernel_samsung_sharkls.git | `6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4` | Same commit | Same commit | **Pass** |
| `vendor/samsung/j3xnlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xnlte.git | `ad737a03772930d10658c6d8d91220c5be62dc8d` | Same commit | Same commit | **Pass** |
| `vendor/samsung/j3xlte` | https://git.pawlick.ing/kangenterprises/android_vendor_samsung_j3xlte.git | `fc867562174ba7a7002915642e29ed56c8dd9b88` | Same commit | Same commit | **Pass** |

Each of these three repositories is available. Its pinned commit is both the `HEAD` and the `lineage-16.0` branch tip. No alternative repository is needed, and no manifest change was made.

All seven Gitea repositories used by the manifest also report their pinned commit as both `HEAD` and `refs/heads/lineage-16.0`; see [logs/2026-12-28-gitea-refs.log](../logs/2026-12-28-gitea-refs.log).

## Problem investigation

No problem was found for the full manifest or the overlay:

- No HTTP 401, 403, 404, 410, or repository-not-found response.
- No "not our ref", "couldn't find remote ref", or missing-commit response.
- No timeout or network failure.
- No duplicate path.
- No mutable branch, tag, or symbolic revision; every revision is a full SHA.
- No Gitea URL missing the `.git` suffix.

Because all pins are reachable, no replacement commits or alternative mirrors were introduced. The source revisions stay exactly as committed.

## Evidence and reproduction

- [logs/2026-12-28-manifest-verification.log](../logs/2026-12-28-manifest-verification.log) — verifier output and environment.
- [logs/manifest-verification-2026-12-28.tsv](../logs/manifest-verification-2026-12-28.tsv) — all 727 per-project results (TSV).
- [logs/manifest-verification-2026-12-28.json](../logs/manifest-verification-2026-12-28.json) — full JSON result, including summary and per-project error text.
- [logs/2026-12-28-gitea-refs.log](../logs/2026-12-28-gitea-refs.log) — `git ls-remote` output for the seven Gitea repositories.
- [tools/verify-manifest-revisions.py](../tools/verify-manifest-revisions.py) — repeatable verifier.

Re-run on a machine with Git and Python 3:

```bash
python3 tools/verify-manifest-revisions.py --mode syntax
python3 tools/verify-manifest-revisions.py --mode network --jobs 8 --timeout 45 --retries 2
```

The network check is also scheduled in [.github/workflows/repository-checks.yml](../.github/workflows/repository-checks.yml) for manual runs, weekly runs, and pushes to `main`.

## Limits

- This check asks each remote for one commit object. It does not download the full tree, so it cannot detect a broken repository that still serves the commit object but has missing files.
- It does not replace the real 7-project subset sync evidence in [logs/2026-12-28-subset-sync.log](../logs/2026-12-28-subset-sync.log), and it does not replace a full `repo sync` and compile on a suitable build host.
- No ROM exists. No build or device test result is claimed.
