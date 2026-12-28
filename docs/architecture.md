# Port architecture

Research checked: **2026-12-28**. This is a design baseline, not an implemented system.

## 1. Goal and boundaries

The target is a phone that boots the Android 9 J3 hardware stack and presents **MIUI 11's real framework, SystemUI, launcher, settings, stock MIUI applications, and visual system**.

The target is **not**:

- LineageOS 16 with a MIUI launcher, icon pack, and theme;
- a MIUI 11 GSI or an Android 9 ROM from another phone with the J3 kernel bolted on without changes;
- a copy of Xiaomi vendor libraries, firmware, or boot images.

The port has three layers:

1. **J3 hardware foundation** — everything needed to boot the board and operate its radios, cameras, audio, sensors, storage, and charger.
2. **MIUI platform** — framework, services, resources, SystemUI, and system apps.
3. **Port glue** — overlays, permissions, SELinux rules, signature handling, native compatibility, packaging, and tests.

## 2. Data and control flow

```text
Samsung bootloader (Odin/download mode; OEM unlock)
        |
        v
J3 boot image: J3 3.10.100 kernel + DTB + J3 ramdisk/init (must stay J3-specific)
        |
        v
init / first-stage mount: J3 fstab, eMMC, /system, /data, /cache
        |
        v
zygote -> system_server
        |      Android 9 base services (from LineageOS 16) + MIUI services/framework
        |      Binder IPC (protocol width must match the modified kernel)
        v
MIUI SystemUI, launcher, Settings, MIUI apps
        |
        v
Android framework APIs -> J3 HALs / native libraries -> /dev, sysfs, kernel drivers
```

The boot image, kernel, device tree blobs, init scripts, HALs, and vendor blobs are J3-owned. The MIUI platform sits on top and uses standard Android 9 interfaces wherever possible.

## 3. Component ownership

| Component | Source | Rule |
| --- | --- | --- |
| Bootloader | Samsung stock | Never package or flash a donor bootloader. |
| Kernel, DTB, modules | J3 `sharkls` 3.10.100 tree | Keep J3 kernel. Add only reviewed changes (for example binder protocol 8) with tests. |
| Boot ramdisk / init | J3 Android 9 base | Keep J3 init, fstab, ueventd, charger, and hardware services. Add MIUI-only init entries narrowly. |
| SELinux policy | J3 base + new port rules | Keep enforcing. Never import Xiaomi policy wholesale. |
| Vendor blobs | J3 vendor trees (Samsung/Spreadtrum) | Keep. Local only; do not commit. Never replace with Redmi 6A files. |
| RIL / modem / SIM | J3 RIL blobs, modem partitions, shims | Keep. Do not touch modem/NV/EFS. |
| Camera HAL | J3 legacy camera HAL1/provider 2.4 | Keep. Test with J3 base app first, then MIUI camera/Gallery. |
| Audio HAL/policy | J3 TinyALSA + Spreadtrum audio | Keep J3 audio routing; adapt MIUI audio policy/resources only where needed. |
| Wi-Fi / Bluetooth / FM | J3 Spreadtrum WCN + firmware | Keep. FM audio is already reported broken on the base. |
| Sensors / lights / vibrator / charger | J3 HALs and sysfs configuration | Keep. |
| Display / graphics | J3 Mali-400, gralloc, HWComposer, ION | Keep. MIUI must render through the same Android 9 graphics stack. |
| MIUI framework and services | Redmi 6A donor (audited) | Integrate selectively. Keep a file list with origin and checksum. |
| MIUI SystemUI, launcher, Settings | Redmi 6A donor | Adapt for 720 × 1280 and J3 absence of Xiaomi hardware features. |
| MIUI stock apps | Redmi 6A donor | Include only licensed, useful apps; remove dependencies on missing Xiaomi hardware/services. |
| Themes, fonts, sounds, wallpapers, boot animation | Redmi 6A donor or original project assets | Licence review first. Adapt boot animation to 720 × 1280. |
| Recovery ZIP and installer | This project | New work. Include only port files and J3-compatible boot image. |
| OTA | This project | Not required for first release. Never reuse Xiaomi OTA URLs or keys. |

## 4. Integration options

### Option A: Rebuild a full MIUI system stack for J3

Take the donor's MIUI platform, adapt it to J3 hardware, and produce a new system image. This is the most authentic option, and the intended end state.

It requires binder protocol 8 (or a rebuilt MIUI native stack), framework/resource merges, signature handling, J3 HAL integration, and a size plan under 2,048 MiB. See [binder-decision.md](binder-decision.md).

### Option B: MIUI framework and apps on top of the LineageOS 16 base

Start from the working LineageOS 16 J3 build. Add the MIUI framework, services, SystemUI, launcher, settings, and apps, then resolve classpath, resource, signature, and SELinux issues.

This is the **preferred incremental path**, because the J3 hardware base is already reported to boot. The final result still has to deliver authentic MIUI behavior, not a theme over LineageOS.

### Option C: Theme over LineageOS or AOSP

Use a launcher, icon pack, and theme engine on LineageOS. This is rejected as a final deliverable. It does not provide MIUI framework behavior, MIUI SystemUI, MIUI Settings, notification shade, recents, security, or themes.

A MIUI GSI or community OEM GSI may be used only as a **reference** for how others solved specific framework problems. It is not an official donor and is not assumed to be licensed for redistribution.

## 5. Hard integration problems

### 5.1 Binder protocol (formerly called binder width)

Observed facts:

- J3 Android 9 kernel config: `CONFIG_ANDROID_BINDER_IPC_32BIT=y`, which selects binder **protocol 7** (32-bit wire fields). The J3 userspace is built for protocol 7 too.
- Redmi 6A MIUI 11 Android 9: `arm32_binder64` — 32-bit ARM kernel and apps with binder **protocol 8** (64-bit-wide wire fields). "64-bit binder" is a misleading name; it does not mean a 64-bit CPU or kernel.

Why it matters: MIUI native libraries and services that link against `libbinder` or `libhwbinder` expect the donor's binder protocol. Donor `libbinder.so` cannot be copied into the J3 system, because the kernel driver and every process must agree on the protocol version.

Decision: **target binder protocol 8 on the J3's existing 32-bit ARM kernel and userspace, after the protocol-7 base build is reproduced and tested.** The J3 kernel 3.10.100 already has protocol-8 type definitions and code paths. It lacks ARM 8-byte `get_user()` support, needs checks for 64-bit transaction sizes on 32-bit `size_t`, and needs a security review. Then add `TARGET_USES_64_BIT_BINDER := true`, clean-rebuild userspace, and test J3 prebuilt vendor binaries that link `libbinder.so`.

Fallback: if protocol 8 fails validation, keep protocol 7 and limit MIUI integration to donor Java/resource components without protocol-8 native binder code. Expect reduced completeness.

See [binder-decision.md](binder-decision.md) for evidence, rejected options, and the full validation gate. Do not transplant MIUI APKs until this gate is settled.

### 5.2 Platform signatures and shared user IDs

MIUI privileged applications are signed with Xiaomi's platform certificate and may use shared user IDs such as `android.uid.system`. The Android 9 base build uses test-keys. Problems:

- A package with a different signature cannot share a user ID or hold signature-level permissions.
- Patching PackageManager to skip signature checks weakens security and may still break other checks.
- Re-signing an APK changes its identity; signature-protected permissions and signature checks between MIUI apps can fail.
- Xiaomi's private signing key is not available and must not be obtained or used improperly.

There is no approved solution yet. Prototype with one privileged MIUI app, document the exact failure, and evaluate options with security and licence consequences. This is a design decision for Milestone 4, not something to hide with a permissive SELinux flag.

### 5.3 System partition and layout

- J3: one 2,048 MiB `system`; vendor files install under `/system/vendor` and `/system/lib`; no `vendor` or `super` partition.
- Redmi 6A: separate `system` (~2,395 MiB data) and `vendor` (~297 MiB data) partitions; Treble-era, system-as-root; `vbmeta` present.
- The donor's `system` data alone is ~347 MiB larger than the entire J3 system partition.

Implications:

- The donor's AOSP base files must not be copied wholesale; the J3 base and MIUI files must be merged and deduplicated.
- Donor `/vendor` must not be copied. J3 vendor/HAL files provide hardware support.
- MIUI applications that expect a vendor partition or Treble VNDK must be adapted or confirmed to work in the legacy layout.
- Every build needs a size report. Optional or duplicate apps must be removed, or moved to a supported data location, before the image can fit. Repartitioning is a last resort with high risk and is not assumed.

### 5.4 Native library collisions

MIUI brings or expects custom native libraries in `system/lib` and `system/lib64` (the latter does not apply to J3). J3 needs its own copies of common libraries such as `libandroid`, `libbinder`, `libc++`, `libcutils`, `libEGL`, `libGLES_mali`, `libgui`, `libui`, and media libraries.

Rules:

- Never overwrite J3 hardware libraries with donor hardware libraries.
- For every donor `.so`, record its SONAME, dependencies (`readelf -d`), ABI (`armeabi-v7a`), and whether the J3 base already provides it.
- Donor framework native libraries must be matched to the MIUI framework build. Mixing AOSP Pie and MIUI Pie versions can cause undefined symbols or crashes.
- Keep a collision report in the build output and resolve each entry with a written reason.

### 5.5 SELinux, permissions, and init

- Use an enforcing policy. Add narrow `allow` rules for MIUI services, app data, properties, and sockets.
- Add `privapp-permissions` XML for MIUI privileged apps. Do not disable the privileged-permission allowlist check globally.
- Add only the init services and property triggers MIUI needs. Keep J3 init ordering.
- Test with `dmesg`, `logcat`, and `dmesg | grep avc` for denials.

### 5.6 Display and resource adaptation

- J3: 720 × 1280, 16:9, 320 dpi, no cutout, physical navigation keys.
- Primary donor Redmi 6A: 720 × 1440, 18:9, no cutout, gesture navigation possible.
- Adapt: status bar height, quick settings row count, notification shade, lock screen, launcher grid, recents, wallpaper crop, boot animation, and Settings headers.
- Use resource overlays and configuration qualifiers (`values-sw...`, `values-...dpi`, `values-notround`) instead of editing hundreds of PNGs or XML files by hand.
- Some 18:9-only visual choices in MIUI 11 must be turned off to keep the 16:9 layout clean.
- Check font coverage and memory use; MIUI fonts and animations cost RAM and storage on a 1.5 GB device.

### 5.7 Themes, Mi Account, and online services

- MIUI Themes may require the theme provider, Xiaomi resource signing, Mi Account, or region services. Some themes can work offline; cloud theme browsing and paid themes probably need Xiaomi services and keys.
- Do not hardcode account credentials, bypass paid theme checks, or ship Xiaomi account services with altered signatures.
- Treat theme support as **partial until tested**. Offline local themes and MIUI visual assets are the realistic first target.
- Security/permission interfaces can work where they use AOSP APIs. Xiaomi-cloud features, anti-theft, Find Device, and region-specific security services may not work without Xiaomi services.

## 6. Framework integration checklist

The exact MIUI 11 file list must come from auditing the donor. Typical tasks include:

- [ ] Record the donor's `BOOTCLASSPATH`, `SYSTEMSERVERCLASSPATH`, `PRODUCT_BOOT_JARS`, and framework jar list.
- [ ] Decide which MIUI jars are added, which are merged into AOSP jars, and which replace AOSP jars.
- [ ] Resolve duplicate classes, boot-classpath order, and class-loader namespaces.
- [ ] Merge resource IDs carefully; avoid breaking AOSP framework resource IDs used by J3 HAL clients.
- [ ] Add MIUI shared libraries and permissions XML to the product makefile.
- [ ] Add `privapp-permissions` entries and verify with `dumpsys package`.
- [ ] Add MIUI services to `SystemServer` startup only through a reviewed patch.
- [ ] Verify `system_server` starts, then `SystemUI`, then launcher, then Settings, then apps.
- [ ] Keep a boot log from every attempt and a rollback image for every flash.

## 7. Build output and release structure

A successful port is expected to produce:

```text
out/target/product/j3xnlte/
├── boot.img                  J3 kernel + adapted J3 ramdisk (not donor boot.img)
├── system.img / system.new.dat*  Fits inside 2,048 MiB
├── vbmeta / verified-boot decision recorded (do not copy donor vbmeta)
└── miui11-j3xnlte-<version>.zip  Recovery-flashable, device-asserted
```

No such output exists today.

## 8. Design decisions to record before coding

| Decision | Needed by | Status |
| --- | --- | --- |
| Primary donor build (V11.0.8.0 vs V11.0.9.0) | Donor audit | Selected: V11.0.9.0 primary, V11.0.8.0 alternate; local extraction pending (see [donor-audit.md](donor-audit.md)) |
| Binder strategy (protocol 8 kernel/userspace change vs fallback) | Before framework integration | Decision recorded: protocol 8 after the base gate, fallback documented; implementation and tests pending (see [binder-decision.md](binder-decision.md)) |
| Signature strategy for MIUI privileged apps | Before SystemUI/Settings bring-up | Open — remote audit records the signing/shared-UID risk (see [donor-audit.md](donor-audit.md)) |
| System fit plan and app removal list | Before first full image | Initial estimate and removal order drafted; actual image size pending (see [donor-audit.md](donor-audit.md)) |
| SELinux domain model and neverallow exceptions | Before enforcing test | Open |
| Final target product name and OTA identity | Before release ZIP | Open |
| Legal permission for any Xiaomi component distribution | Before public release | Open |
