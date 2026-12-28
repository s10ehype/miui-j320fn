# Binder architecture decision

Research checked: **2026-12-28**.

This document records an engineering decision based on source inspection and public evidence. **No kernel, ROM, or device test was run for this document.** The current project still has no reproduced base build and no device test results.

## 1. Decision

**Adopt binder protocol 8 (the so-called "64-bit binder ABI") on the existing 32-bit ARM J3 kernel and 32-bit ARM userspace as the target for MIUI 11 integration.**

This is a conditional decision, not a completed change:

1. First reproduce and test the current protocol 7 base build (P1 in [porting-guide.md](porting-guide.md)).
2. Then implement protocol 8 as one coordinated kernel and userspace change on a separate branch, with the validation steps in section 7.
3. If protocol 8 cannot pass those steps, fall back to keeping protocol 7 and restricting MIUI integration to donor Java/resource components that do not need donor protocol-8 native code. Expect reduced MIUI completeness or more manual native work on that fallback.

Do **not** switch to a 64-bit kernel or a 64-bit userspace. Do **not** copy donor `libbinder.so` or donor `libhwbinder.so` into the J3 system. Do **not** enable protocol 8 by flipping a kernel config line without the missing ARM 8-byte `get_user()` support and a clean userspace rebuild.

### Terminology correction

"64-bit binder" is misleading. Binder protocol 8 widens binder wire fields (`binder_size_t`, `binder_uintptr_t`) to 64 bits. It does **not** require a 64-bit CPU, a 64-bit kernel, or 64-bit userspace:

- Protocol 7 uses 32-bit wire fields and is the legacy all-32-bit mode.
- Protocol 8 uses 64-bit wire fields. A 32-bit process stores its 32-bit addresses in those wider fields.
- The kernel and every J3 process remain 32-bit ARM (`armeabi-v7a`). The J3 SoC is an ARMv7-A Cortex-A7, so a 64-bit kernel or userspace is not an option anyway.

Use "binder protocol 8" or "64-bit-wide binder ABI" in project documents instead of "64-bit binder".

## 2. Evidence

### 2.1 Current J3 base uses protocol 7

Verified by source inspection of the pinned repositories:

| Item | Evidence | Result |
| --- | --- | --- |
| Device architecture | `device/samsung/sharkls-common/BoardConfigCommon.mk` at `92dbe4b904aaba96d6d699461ed1dd5b37c39fdc`: `TARGET_ARCH := arm`, `TARGET_CPU_ABI := armeabi-v7a`, `TARGET_CPU_VARIANT := cortex-a7`; no `TARGET_USES_64_BIT_BINDER` setting | 32-bit ARM device |
| Kernel version | `kernel/samsung/sharkls/Makefile` at `6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4`: `VERSION = 3`, `PATCHLEVEL = 10`, `SUBLEVEL = 100` | Linux 3.10.100 |
| Kernel binder config | `arch/arm/configs/j3xnlte_lineage_defconfig` lines 3127-3129: `CONFIG_ANDROID_BINDER_IPC=y`, `CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"`, `CONFIG_ANDROID_BINDER_IPC_32BIT=y` | Kernel serves protocol 7 |
| Kernel option is selectable | `drivers/staging/android/Kconfig` lines 22-27: `ANDROID_BINDER_IPC_32BIT` has a prompt ("Use old (Android 4.4 and earlier) 32-bit binder API"), `depends on !64BIT && ANDROID_BINDER_IPC`, `default y` | Unlike a promptless Kconfig symbol, the defconfig can override the default |
| UAPI type switch | `drivers/staging/android/uapi/binder.h` lines 91-95: `binder_size_t` and `binder_uintptr_t` are `__u32` under `BINDER_IPC_32BIT`, otherwise `__u64`; lines 229-233: protocol version 7 under `BINDER_IPC_32BIT`, otherwise version 8 | Driver headers already define both protocols |
| Driver protocol reporting | `drivers/staging/android/binder.c` line 4632 returns `BINDER_CURRENT_PROTOCOL_VERSION` from `BINDER_VERSION` | Protocol is chosen by kernel config |
| Userspace build flag | `device/samsung/sharkls-common/BoardConfigCommon.mk` does not set `TARGET_USES_64_BIT_BINDER`. Pinned `build/make/core/soong_config.mk` sets `BINDER32BIT := true` when both `TARGET_USES_64_BIT_BINDER` and `TARGET_IS_64_BIT` are not `true`. Pinned `frameworks/native/libs/binder/Android.bp` adds `-DBINDER_IPC_32BIT=1` when product variable `binder32bit` is true. `system/libhwbinder/Android.bp` has the same product-variable rule. | J3 base userspace is built for protocol 7 |
| Protocol check at runtime | Pinned `frameworks/native/libs/binder/ProcessState.cpp` lines 387-397: if the driver's `BINDER_VERSION` does not equal the userspace `BINDER_CURRENT_PROTOCOL_VERSION`, `open_driver()` closes the fd and fails with "Binder driver protocol(%d) does not match user space protocol(%d)!" | Kernel and userspace must match exactly |

This is consistent with the third-party report that the current LineageOS 16 J3 build boots with the J3 kernel: both sides of that base use protocol 7. That boot has not been reproduced by this project.

### 2.2 What the J3 kernel already has and what is missing for protocol 8

The J3 binder source is already a newer, split implementation (`binder.c`, `binder_alloc.c`, `binder_trace.h`, `uapi/binder.h`). The protocol width is mostly selected by the header typedefs; `binder.c` uses `binder_uintptr_t` and `binder_size_t` throughout and has no separate 32-bit-only transaction format. This makes protocol 8 a bounded change rather than a new driver port. However, source inspection found real gaps:

1. **ARM 8-byte `get_user()` is missing.**
   - `arch/arm/include/asm/uaccess.h` `__get_user_check` (lines 122-141) and `__get_user_err` (lines 238-256) handle sizes 1, 2, and 4 only; anything else goes to `__get_user_bad()`.
   - `arch/arm/lib/getuser.S` defines only `__get_user_1`, `__get_user_2`, and `__get_user_4` (plus the bad path).
   - `put_user` already has 8-byte support (`__put_user_8` and `__put_user_asm_dword`), but that is not enough.
   - With protocol 8, `binder_uintptr_t` is 64 bits, and `binder.c` calls `get_user()` on `binder_uintptr_t` values in several places, including lines 3417, 3420, 3489, 3610, 3730, 3810, and 3815. Those calls cannot work correctly on this tree until the ARM 8-byte `get_user()` support is ported.

2. **The driver has never been built or tested in protocol-8 mode on this tree.** No kernel build was possible here (no ARM toolchain or build host).

3. **64-bit transaction sizes on a 32-bit kernel need a size review.** In the J3 tree, `binder_transaction()` passes `binder_size_t` (64-bit in protocol 8) `data_size` and `offsets_size` into `binder_alloc_new_buf()`, whose parameters are `size_t` (32-bit on this kernel). The allocator has overflow checks for `size_t` arithmetic, but a value above `SIZE_MAX` can be truncated before those checks. Newer binder work on 32-bit kernels adds explicit size checks for this case. Review and add those checks as part of the protocol-8 work.

4. **Driver security patch level must be reviewed before use with MIUI.** The driver contains modern binder allocation and poll/wakeup code, but its exact upstream patch level is unknown. Compare it with a maintained 3.10/4.9 Android binder tree and carry the relevant fixes. This review is separate from, and required by, the protocol change.

5. **J3 prebuilt vendor binaries that link `libbinder.so` need a compatibility audit.** A read-only scan of the synced 7-project subset (113 ELF files under `vendor/sprd`, `vendor/samsung/common`, `device/samsung/sharkls-common`, and `hardware/samsung`; `vendor/samsung/j3xnlte` and `vendor/samsung/j3xlte` were not in that subset) found 6 files with a `NEEDED` entry for `libbinder.so`:
   - `vendor/sprd/modules/libcamera/libs/libynoise.so`
   - `vendor/sprd/modules/libgpu/gpu/driver/debug/libGLES_mali.so`
   - `vendor/sprd/modules/libgpu/gpu/driver/usr/libGLES_mali.so`
   - `device/samsung/sharkls-common/ims/lib/libims_engine.so`
   - `device/samsung/sharkls-common/gps/libwrappergps.so`
   - `device/samsung/sharkls-common/gps/gpsd`

   These binaries call into `libbinder.so`; rebuilding `libbinder.so` for protocol 8 changes the wire layout behind that library. They must be tested with the protocol-8 build, especially camera/GPU, GPS, and IMS. The scan is partial and is not a pass result.

### 2.3 The Redmi 6A donor is a 32-bit ARM platform with protocol 8

The selected donor is Redmi 6A (`cactus`), MIUI 11 Global Stable **V11.0.9.0.PCBMIXM**, Android 9 (see [donor-research.md](donor-research.md)). Public evidence checked:

- The resolved kernel config for **V11.0.9.0.PCBMIXM** (archived from the official firmware) is a **Linux/arm 4.9.117** configuration:
  - `CONFIG_ARM=y`
  - `CONFIG_CPU_V7=y`
  - `CONFIG_AEABI=y`
  - no `CONFIG_64BIT`
  - `CONFIG_ARCH_MTK_PROJECT="k62mv1_32_bsp"`
  - `CONFIG_ANDROID_BINDER_IPC=y`
  - `CONFIG_ANDROID_BINDER_DEVICES="binder,hwbinder,vndbinder"`
  - `# CONFIG_ANDROID_BINDER_IPC_32BIT is not set`
- Therefore the donor uses a **32-bit ARM kernel that serves binder protocol 8**. It is not a 64-bit kernel.
- TrebleDroid's Xiaomi table lists Redmi 6A as **`arm (arm_binder64)`**: 32-bit userspace with protocol 8 binder.
- Community reports for `cactus` say Android 9 MIUI builds require an `arm32_binder64` GSI, while older Android 8 MIUI builds used ARM 32-bit-only. Android's GSI documentation also states that Android 9 does not support the 32-bit binder interface for GSIs; both 32-bit and 64-bit GSIs use the 64-bit binder interface.

**What is verified vs. assumed for the donor:** The kernel config above and TrebleDroid's table were read directly during this research. The donor's `system/build.prop` and native ELF files were not extracted here, so the 32-bit userspace classification and the exact list of donor native binder users are third-party evidence and an audit task, not a direct file inspection in this document. The official Xiaomi firmware is not in this repository.

### 2.4 A 32-bit ARM 3.10 kernel with protocol 8 has a real precedent

LineageOS's Motorola msm8916 tree is a closely related precedent:

- Kernel: `LineageOS/android_kernel_motorola_msm8916`, branch `lineage-17.1`, inspected at `ccff8f0ae7be1a4b74d118faeed98453fedde8ad`, Linux **3.10.108**, 32-bit ARM.
- Its binder driver has no `ANDROID_BINDER_IPC_32BIT` Kconfig option; its `msm8916_defconfig` sets only `CONFIG_ANDROID_BINDER_IPC=y` with the three device nodes, so it serves protocol 8.
- Its `arch/arm/include/asm/uaccess.h` and `arch/arm/lib/getuser.S` contain the 8-byte `get_user()` support (`__get_user_8` and `__get_user_lo8`).
- Its device commit `8d9083d5d3935803925f99202ee63193989e803f` ("msm8916-common: Use 64-bit binder API") adds `TARGET_USES_64_BIT_BINDER := true` to `BoardConfigCommon.mk`. The commit message says: "64-bit binder is 100% compatible with 32-bit kernel and userspace".

This proves that protocol 8 on a 32-bit ARM kernel with 32-bit userspace is technically supported. It is a reference for the required changes, not a patch to copy blindly: J3 is Linux 3.10.100, keeps binder under `drivers/staging/android/`, has a different `uaccess.h` layout, and lacks the 8-byte `get_user()` code that msm8916 already carries.

The required ARM change itself is upstream commit `e38361d032f1` ("ARM: 8091/2: add get_user() support for 8 byte types"), which adds the `__get_user_8` and `__get_user_lo8` assembly helpers and the case 8 in `uaccess.h`.

### 2.5 What donor native code actually requires

The donor system contains both Java/DEX code and native ELF files. The binder width matters for the native ELF files that use binder directly:

- A process that ships or links the donor's `libbinder.so`/`libhwbinder.so` was compiled with protocol-8 struct layouts. On the J3 protocol-7 kernel it fails the version check in `ProcessState` or mis-parses transactions.
- A donor native daemon or JNI library that opens `/dev/binder` directly or embeds binder structs has the same protocol-8 requirement.
- MIUI framework JARs, APKs containing only DEX/resources, and visual assets do not themselves set the kernel binder protocol. If they run on the J3 framework and call Java binder APIs backed by J3's own `libbinder.so`, they can use protocol 7. That does not make the full donor stack protocol-7 compatible.

**Unknown until the donor audit:** which MIUI components ship native binder clients, and whether the core SystemUI/launcher/services can work without them. This document does not claim all MIUI code needs protocol 8, nor that a Java/resources-only port is sufficient for the project goal.

## 3. Options considered

| Option | Description | Feasibility | Consequences | Verdict |
| --- | --- | --- | --- | --- |
| **A. Coordinated protocol 8** | Port ARM 8-byte `get_user()`, clear `CONFIG_ANDROID_BINDER_IPC_32BIT`, set `TARGET_USES_64_BIT_BINDER := true`, clean-rebuild J3 kernel and userspace | Supported by 32-bit ARM 3.10 precedent; J3 driver already has protocol-8 types and code paths; missing pieces are known | Matches the Redmi 6A donor's binder ABI; keeps 32-bit ARM CPU/kernel/userspace and keeps J3 hardware stack. Requires kernel patch review, clean userspace rebuild, and testing of prebuilt J3 vendor blobs | **Chosen target**, after the base build gate |
| **B. Keep protocol 7; Java/resource-only donor integration** | Keep current J3 binder; add only MIUI assets, resources, JARs, and APKs that do not bring donor protocol-8 native binder code | Possible only for a subset; donor compatibility unknown | Avoids kernel change; cannot use donor native binder libraries/services unchanged; may lose MIUI functions or require reverse engineering; risks a partial result that is not genuine MIUI | Fallback only if A fails |
| **C. Rebuild/port donor native services against protocol 7** | Patch or recompile MIUI native code for 32-bit binder | MIUI service sources are not available | Fragile binary patching, unknown scope, likely signature/ABI side effects | Reject as first route |
| **D. Copy donor `libbinder.so`/`libhwbinder.so` to J3** | Run donor protocol-8 library on J3 protocol-7 kernel | Fails immediately at the protocol version check, or corrupts transactions | Breaks the J3 base and its HALs; not a solution | Reject |
| **E. Switch J3 to a 64-bit kernel/userspace** | Use an arm64 kernel and 64-bit userspace | Not supported by the Cortex-A7 SoC (ARMv7-A, 32-bit only) | Cannot boot; also J3 vendor blobs are 32-bit | Reject |
| **F. Find an Android 9 MIUI donor with protocol 7** | Choose a different Android 9 donor whose kernel/userspace uses 32-bit binder | No such verified donor exists; Android 9 GSIs and MIUI 11 Android 9 devices use protocol 8; older protocol-7 MIUI builds are Android 8.x and fail the Android 9 requirement | Wrong Android base or still protocol 8 | Reject unless a verified exception is found during donor audit |

## 4. Reasoning for the decision

1. **The donor cannot be treated as binder-neutral.** Redmi 6A MIUI 11 serves protocol 8 on a 32-bit ARM kernel, and its native binder users expect protocol 8. The project's goal requires MIUI framework, SystemUI, services, Settings, and apps; at least some useful donor native components are likely to need the donor's binder ABI. A protocol-7 base would either force a restricted Java-only port or require unsupported binary modifications.
2. **Protocol 8 is not a 64-bit architecture change.** J3 stays 32-bit ARM from CPU through userspace. The wire fields widen to 64 bits. This is a supported configuration on 32-bit ARM kernels and is already used by the donor itself (32-bit Linux 4.9 ARM kernel).
3. **The J3 kernel is closer to ready than a "backport binder from scratch" estimate suggests.** The driver already defines both protocol layouts and uses `binder_uintptr_t`/`binder_size_t` in the transaction paths. The main missing kernel piece is ARM 8-byte `get_user()`, plus the 64-bit size/security review listed above.
4. **The change is still a gate, not a casual config flip.** The 8-byte `get_user()` gap would break protocol-8 binder calls; the userspace must be rebuilt cleanly; prebuilt J3 blobs that link `libbinder.so` need testing; and the kernel driver needs a security review. Doing this before a known-good base build would make failures hard to separate.
5. **A fallback exists if the change fails validation.** The protocol-7 base can remain the hardware foundation while the project limits MIUI integration to donor Java/resource components that do not require donor native binder code, or pauses to reassess the donor. That fallback is explicitly not the preferred "genuine MIUI 11" end state.

## 5. Implementation plan (not executed here)

When the base build gate is passed, implement in two coordinated parts. Keep the protocol-7 boot and system images for rollback.

### 5.1 Kernel changes

1. **Port ARM 8-byte `get_user()` support.**
   - Add `__get_user_8` and `__get_user_lo8` helpers to `arch/arm/lib/getuser.S`, adapted from upstream ARM patch 8091/2 (`e38361d032f1`) and the msm8916 3.10.108 example.
   - Update both `__get_user_check` and `__get_user_err` in `arch/arm/include/asm/uaccess.h` for `sizeof(*(ptr)) == 8`, including the register type change from `unsigned long __r2` to `typeof(x) __r2` and the big-endian `lo8` path. J3's header differs from msm8916's, so adapt the patch; do not overwrite the file.
   - Keep `put_user()` 8-byte support as-is; it is already present.
2. **Clear the protocol-7 kernel option.** In `arch/arm/configs/j3xnlte_lineage_defconfig`, replace `CONFIG_ANDROID_BINDER_IPC_32BIT=y` with `# CONFIG_ANDROID_BINDER_IPC_32BIT is not set`. Confirm the resolved `.config` keeps it unset and that `BINDER_CURRENT_PROTOCOL_VERSION` resolves to 8.
3. **Review 64-bit transaction sizes.** Add explicit checks that `binder_size_t` values (`data_size`, `offsets_size`, `extra_buffers_size`) fit in `size_t` and cannot truncate before allocation/copy on this 32-bit kernel.
4. **Review driver security fixes.** Compare `drivers/staging/android/binder.c`, `binder_alloc.c`, and headers with a maintained Android 3.10/4.9 binder tree; carry relevant fixes and record each one in `patches/kernel/`. Do not claim the driver is secure without that review.
5. **Build the kernel** with the J3 defconfig and pinned ARM toolchain. Confirm 32-bit ARM output. No 64-bit kernel config or ARM64 change is part of this work.

### 5.2 Userspace changes

1. **Switch the product binder variable.** Add `TARGET_USES_64_BIT_BINDER := true` to `device/samsung/sharkls-common/BoardConfigCommon.mk` (and check device-specific makefiles if they override it).
2. **Clean-build all J3 userspace.** Run a clean build (remove `out/`) so `libbinder`, `libhwbinder`, and every other module using the `binder32bit` product variable are rebuilt without `-DBINDER_IPC_32BIT=1`. Do not mix old protocol-7 objects or prebuilt J3 `libbinder`/`libhwbinder` with the new build.
3. **Audit prebuilt J3 vendor ELFs.** Re-scan the full vendor trees (including `vendor/samsung/j3xnlte` and `vendor/samsung/j3xlte`) for `NEEDED libbinder.so`/`libhwbinder.so` and direct binder ioctl use. The partial scan found the six files listed in section 2.2. Keep the J3 blobs; test them with the rebuilt binder library. Do not replace them with donor libraries.
4. **Do not copy donor binder libraries.** All binder libraries in the build must come from the J3 LineageOS 16 source build with protocol 8 enabled.

## 6. Validation required before protocol 8 is accepted

All checks below require a real build host and the SM-J320FN; none were run here.

1. **Baseline:** Current protocol-7 base builds from the pinned manifest, boots on the phone, and passes the base smoke test. Keep its boot and system images as rollback.
2. **Kernel build/config:** Kernel compiles with `CONFIG_ANDROID_BINDER_IPC=y`, `CONFIG_ANDROID_BINDER_IPC_32BIT` unset, and the three binder devices enabled. Record the resolved config.
3. **Userspace build:** Clean build completes; check the build log (no `-DBINDER_IPC_32BIT=1` for `libbinder`/`libhwbinder`) and inspect the built libraries/symbols for 64-bit `binder_size_t` if possible.
4. **Protocol handshake:** On device, confirm `/dev/binder`, `/dev/hwbinder`, and `/dev/vndbinder` report protocol 8 (`BINDER_VERSION` ioctl). Boot logs must not contain `Binder driver protocol(7) does not match user space protocol(8)` or the reverse.
5. **Binder/HIDL smoke:** `servicemanager`, `hwservicemanager`, and `vndservicemanager` start; `service list` and `lshal` respond; a small 32-bit client/service round-trip succeeds over each binder device.
6. **Hardware regression test:** Repeat the full base smoke test: display, touch, audio, microphone, camera, Wi-Fi, Bluetooth, calls/SMS/mobile data, GPS, sensors, storage, charging, battery, NFC if present; include camera/GPU, GPS, and IMS/telephony because prebuilt J3 libraries link `libbinder.so`.
7. **Stability and policy:** SELinux remains enforcing with no new critical denials; boot survives repeated reboots and a 30-minute stress run; record `dmesg` and `logcat` binder errors.
8. **Donor test (after donor audit):** On this protocol-8 base, test one extracted 32-bit donor native binder client or service in a local-only test image (never committed). Do not claim MIUI compatibility until the donor audit identifies the actual components and the test passes.

**Stop/rollback condition:** If the protocol-8 kernel cannot boot, or display/touch/RIL/camera/audio regressions cannot be fixed, restore the protocol-7 boot and system images and use fallback option B or pause to reassess. Do not leave a half-converted system (protocol-8 kernel with protocol-7 userspace, or the reverse): the mismatch fails at `ProcessState` open.

## 7. Open questions and unknowns

- Whether the J3 binder driver and ARM 8-byte `get_user()` port compile and work correctly on Linux 3.10.100; only static inspection was possible here.
- Exact patch level of the J3 binder driver and which security fixes are missing.
- Whether the six known J3 prebuilt libraries that link `libbinder.so` (and any in the unsynced vendor trees) work with a protocol-8 `libbinder.so`; only device testing can prove this.
- The complete list of Redmi 6A MIUI 11 native libraries/services that use binder directly and require protocol 8. This needs donor extraction and ELF analysis (donor audit), not assumptions.
- Whether donor JNI/native components require other Android 9 or 64-bit-kernel-only features beyond binder width; the donor audit must check their ELF class (must be 32-bit ARM) and dependencies.
- Memory and performance impact of protocol 8 and MIUI on 1.5 GB RAM; not measured.

## 8. Document updates

On 2026-12-28 this decision was linked from `README.md`, `TODO.md`, `docs/architecture.md`, `docs/android9-base.md`, `docs/donor-research.md`, `docs/donor-audit.md`, `docs/compatibility.md`, `docs/porting-guide.md`, and `docs/build-guide.md`. Those documents now describe binder protocol 7 and protocol 8 and no longer imply that the J3 must move to a 64-bit CPU, kernel, or userspace.

Redmi 6A MIUI 11 also uses a 32-bit ARM kernel (Linux 4.9.117) with protocol 8. That is evidence that protocol 8 is supported on a 32-bit kernel, not evidence that the full port will work.

## 9. Sources

### Project sources inspected

- Pinned J3 kernel (`6457de78a6d5d67ee885bc3a1ec40cb4bd6b65a4`): https://git.pawlick.ing/kangenterprises/android_kernel_samsung_sharkls
  - `Makefile`, `arch/arm/configs/j3xnlte_lineage_defconfig`, `arch/arm/include/asm/uaccess.h`, `arch/arm/lib/getuser.S`
  - `drivers/staging/android/Kconfig`, `drivers/staging/android/binder.h`, `drivers/staging/android/binder.c`, `drivers/staging/android/binder_alloc.c`, `drivers/staging/android/uapi/binder.h`
- Pinned J3 common device tree (`92dbe4b904aaba96d6d699461ed1dd5b37c39fdc`): https://git.pawlick.ing/kangenterprises/android_device_samsung_sharkls-common — `BoardConfigCommon.mk`, `system.prop`, `manifest.xml`
- Pinned LineageOS 16 build system (`1bfc37a3258f1129411e934abc341de9a60e7aaf`): https://github.com/LineageOS/android_build/blob/1bfc37a3258f1129411e934abc341de9a60e7aaf/core/soong_config.mk
- Pinned LineageOS 16 `frameworks/native` (`38be48f36da1acd812670fbecb75bffca9b4cd98`):
  - https://github.com/LineageOS/android_frameworks_native/blob/38be48f36da1acd812670fbecb75bffca9b4cd98/libs/binder/Android.bp
  - https://github.com/LineageOS/android_frameworks_native/blob/38be48f36da1acd812670fbecb75bffca9b4cd98/libs/binder/ProcessState.cpp
  - `libs/binder/Parcel.cpp` (for `binder_size_t` object-offset handling)
- Pinned LineageOS 16 `system/libhwbinder` (`5baf0b1db573f8da519d80afdfcb25042d84b8b5`): https://github.com/LineageOS/android_system_libhwbinder/blob/5baf0b1db573f8da519d80afdfcb25042d84b8b5/Android.bp
- Local synced 7-project subset at `/tmp/miui-j3xnlte-pinned-subset/tree` (read-only ELF scan of 113 files; not a complete vendor scan)
- Existing project docs: [README.md](../README.md), [TODO.md](../TODO.md), [architecture.md](architecture.md), [android9-base.md](android9-base.md), [donor-research.md](donor-research.md), [porting-guide.md](porting-guide.md), [compatibility.md](compatibility.md)

### Binder and ARM references

- Android GSI documentation, "64-bit binder interface": https://source.android.com/docs/core/tests/vts/gsi
- ARM patch `e38361d032f1` ("ARM: 8091/2: add get_user() support for 8 byte types"): https://github.com/torvalds/linux/commit/e38361d032f12f42ddc6d8e2028f6668da696d14
- LKML patch "binder: allow ANDROID_BINDER_IPC_32BIT to be unselected on 32bit ARM" (2017): https://lists.infradead.org/pipermail/linux-arm-kernel/2017-August/528112.html
- LineageOS msm8916 kernel 3.10.108 (`ccff8f0ae7be1a4b74d118faeed98453fedde8ad`, branch `lineage-17.1`): https://github.com/LineageOS/android_kernel_motorola_msm8916/tree/ccff8f0ae7be1a4b74d118faeed98453fedde8ad
  - `arch/arm/include/asm/uaccess.h`, `arch/arm/lib/getuser.S`, `arch/arm/configs/msm8916_defconfig`, `drivers/android/Kconfig`
- msm8916 device commit enabling `TARGET_USES_64_BIT_BINDER := true`: https://github.com/LineageOS/android_device_motorola_msm8916-common/commit/8d9083d5d3935803925f99202ee63193989e803f
- `rdkcentral/linux_binder_idl` protocol reference (secondary, not an Android authority): https://github.com/rdkcentral/linux_binder_idl/blob/develop/PROTOCOL.md

### Redmi 6A donor references

- Redmi 6A `V11.0.9.0.PCBMIXM` page (Android 9, kernel 4.9.117, fingerprint): https://xmfirmwareupdater.com/miui/cactus/stable/V11.0.9.0.PCBMIXM
- Resolved kernel config for Redmi 6A `V11.0.9.0.PCBMIXM`: https://xmfirmwareupdater.com/kernel-configs/3d3ddc7afc0b5da342980fde69c0ca99aedfd8dab8189ed293763dc9a98cc7bb.txt/
- TrebleDroid Xiaomi device table (`cactus` listed as `arm (arm_binder64)`): https://github.com/TrebleDroid/treble_experimentations/wiki/Xiaomi
- Redmi 6A GSI community thread: https://github.com/phhusson/treble_experimentations/issues/605
- 4PDA Redmi 6A forum reports that Android 9 MIUI requires arm32_binder64 GSI images (third-party reports, in Russian): https://4pda.to/forum/index.php?act=Print&client=printer&f=1247&t=950105
- Xiaomi firmware listing and MD5 for `V11.0.9.0.PCBMIXM`: https://xiaomifirmware.com/firmware/cactus
