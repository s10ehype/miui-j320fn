# Logs

This folder holds saved evidence from verification and build checks. Do not edit a log to make a result look better. Add a new dated log for a new run.

> **No ROM build log exists.** These logs cover manifest verification, a small pinned subset sync, wrapper/host checks, and a failed build-host prerequisite check.

| File | What it records | Date |
| --- | --- | --- |
| [2026-12-28-manifest-verification.log](2026-12-28-manifest-verification.log) | Summary of syntax and remote verification of all 718 full-manifest projects and 9 overlay projects | 2026-12-28 |
| [manifest-verification-2026-12-28.tsv](manifest-verification-2026-12-28.tsv) | Per-project result table for the remote checks (project, remote type, pinned SHA, result, attempts) | 2026-12-28 |
| [manifest-verification-2026-12-28.json](manifest-verification-2026-12-28.json) | Machine-readable report for the same remote checks | 2026-12-28 |
| [2026-12-28-gitea-refs.log](2026-12-28-gitea-refs.log) | `git ls-remote` checks of Gitea `HEAD` and `refs/heads/lineage-16.0` against pinned revisions | 2026-12-28 |
| [2026-12-28-subset-sync.log](2026-12-28-subset-sync.log) | 7-project subset sync; all 7 checked-out commits matched the pinned manifest | 2026-12-28 |
| [2026-12-28-build-attempt.log](2026-12-28-build-attempt.log) | Build-host limits and the failed full-sync/build attempt on the Freebuff VM | 2026-12-28 |
| [2026-12-28-build-env-validation.log](2026-12-28-build-env-validation.log) | Host check-only output, exact missing prerequisites, and disk/CPU/RAM warnings | 2026-12-28 |
| [2026-12-28-github-actions.log](2026-12-28-github-actions.log) | GitHub REST API record of workflow runs, jobs, and step results for PR #2 and the merged `main` commit | 2026-12-28 |

## Reading the raw logs after the repository cleanup

The logs were captured before the repository was flattened from `MIUI11-J320FN/` to the repository root. Raw log lines can contain the old `MIUI11-J320FN/` path prefix. That prefix is historical; current commands and links use root paths such as `scripts/build-base.sh` and `docs/`.

Checksums for the logs are in [checksums/SHA256SUMS](../checksums/SHA256SUMS). The network verification report can be reproduced with:

```bash
python3 tools/verify-manifest-revisions.py --mode syntax
python3 tools/verify-manifest-revisions.py --mode network --jobs 8 --timeout 45 --retries 2 \
  --report-json logs/manifest-verification-<date>.json \
  --report-tsv logs/manifest-verification-<date>.tsv
```

Logs must not contain phone serial numbers, IMEI, account names, donor files, or ROM binaries. Keep hardware test logs outside Git; redact private data before sharing.
