# Checksums

`SHA256SUMS` records SHA-256 hashes of the pinned manifests, the subset verification tool, the build-attempt report, and the saved logs. Verify them from the `MIUI11-J320FN/` directory:

```bash
sha256sum -c checksums/SHA256SUMS
```

**There is no ROM checksum.** No ROM ZIP was built. Do not add a placeholder or invented ROM hash. Add the first real ROM SHA-256 only after a successful build, next to the build log and test record.
