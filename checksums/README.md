# Checksums

`SHA256SUMS` records SHA-256 hashes for the project's pinned inputs, verification tools, build scripts, logs, and evidence documents. Verify them from the repository root:

```bash
sha256sum -c checksums/SHA256SUMS
```

Covered files:

- `manifest/lineage-16.0-j3xnlte-pinned.xml` and `manifest/local_manifest.xml`
- `scripts/build-base.sh`, `scripts/build-base.ps1`, and `scripts/build-base.cmd`
- `tools/verify-pinned-subset.sh`, `tools/verify-manifest-revisions.py`, `tools/check-repository.py`, and `tools/test-build-script.sh`
- build-attempt, subset-sync, manifest-verification, Gitea-ref, build-environment, and GitHub Actions logs
- build-attempt, manifest-verification, build-environment-validation, cleanup, binder-decision, donor-audit, and hardware-test-suite documents
- this README

The full manifest and local overlay were verified against their remotes on 2026-12-28: 718/718 full-manifest projects and 9/9 overlay projects reachable at their pinned commits. See [docs/manifest-verification-2026-12-28.md](../docs/manifest-verification-2026-12-28.md).

**There is no ROM checksum.** No ROM ZIP was built. Do not add a placeholder or invented ROM hash. Add the first real ROM SHA-256 only after a successful build, next to the build log and test record.
