# Redmi 6A MIUI 11 donor audit

Audit checked: **2026-12-28**.

## 1. Decision and scope

**Primary donor selected: Redmi 6A (`cactus`), MIUI 11 Global Stable `V11.0.9.0.PCBMIXM`, Android 9 (SDK 28).**

**Approved alternate: Redmi 6A (`cactus`), MIUI 11 Global Stable `V11.0.8.0.PCBMIXM`, Android 9.**

The donor supplies only MIUI platform files: framework jars and dex/vdex, MIUI resource packages, SystemUI, launcher, Settings, MIUI applications, permissions XML, fonts, sounds, and visual assets. The Samsung Galaxy J3 (2016) SM-J320FN keeps its own kernel, boot ramdisk, HALs, vendor blobs, partition layout, and hardware configuration. This audit does not download, extract, or commit proprietary Xiaomi files.

### Evidence labels used in this document

- **Verified** — checked directly from the official Xiaomi file server, the remote ZIP index/metadata, the public dump file list and properties for the exact build, or the project's own source/base measurements.
- **Published** — stated by a reputable third party (XDA, firmware archive, TrebleDroid, GSMArena, Xiaomi FAQ). Not independently tested here.
- **Estimate** — a planning number derived from measured data; must be confirmed during local extraction or a real build.
- **Unknown** — needs local extraction, a build, or a device test.

### Key findings

| Finding | Status | Consequence |
| --- | --- | --- |
| `V11.0.9.0.PCBMIXM` is an official Global MIUI 11 Android 9 build for `cactus` | Verified | Valid framework/UI donor; exact package and metadata confirmed |
| Recovery ZIP is 1,482,026,698 bytes; Fastboot package is 1,806,560,244 bytes | Verified | Large download; verify full hash locally before extraction |
| Build fingerprint: `xiaomi/cactus/cactus:9/PPR1.180610.011/V11.0.9.0.PCBMIXM:user/release-keys` | Verified | Matches official metadata and public dump |
| CPU app ABI list: `armeabi-v7a,armeabi`; `abilist64` is empty | Verified | Donor apps are 32-bit ARM, compatible with J3 app width |
| A/B device: false; separate `system` and `vendor` partitions; system-as-root | Verified | J3 has no `vendor` or `super` partition; donor vendor files are not usable |
| Donor system partition is 2,560 MiB; written system data is about 2,395.0 MiB | Verified | J3 system is 2,048 MiB; full copy is about 347 MiB too large before J3 additions |
| Donor uses binder protocol 8 (64-bit-wide wire fields) with 32-bit apps (`arm_binder64`) | Published | J3 kernel is configured for protocol 7; this is a hard integration gate. See [binder-decision.md](binder-decision.md). |
| MIUI 11 Android 9 puts `miui.apk` and `miuisystem.apk` on the boot classpath; no `miui-framework.jar`/`miui-services.jar` were found in the exact dump | Verified | Do not copy newer MIUI/HyperOS jar layouts into this port |
| Donor build uses Xiaomi release keys and a large `privapp-permissions-miui.xml` allowlist | Verified | Platform signature and shared-UID strategy is unresolved and security-sensitive |
| Donor screen is 720 × 1440 (18:9) at 320 dpi; J3 is 720 × 1280 (16:9) at 320 dpi | Verified / documented | Same density bucket, but vertical layout, wallpapers, and navigation need adaptation |
| Xiaomi's agreement restricts redistribution and use on non-Xiaomi devices | Verified | Local research only unless written permission is obtained |

## 2. Exact donor firmware verification

### 2.1 Selected build

| Item | Value |
| --- | --- |
| Marketing name | Redmi 6A |
| Codename | `cactus` |
| Region / branch | Global / Stable |
| MIUI version | `V11.0.9.0.PCBMIXM` |
| Android version / SDK | Android 9 / API 28 (`PPR1.180610.011`) |
| Build type / keys | `user` / `release-keys` (Xiaomi release keys) |
| Security patch | `2020-08-01` |
| Build date | 2020-09-16 (package upload 2020-09-22) |
| Recovery ZIP | `miui_HM6AGlobal_V11.0.9.0.PCBMIXM_ad95ef825f_9.0.zip` |
| Recovery ZIP size | **1,482,026,698 bytes** (1.38 GiB) |
| Published MD5 (recovery) | `ad95ef825f5c37cbf41869986a705467` |
| Fastboot package | `cactus_global_images_V11.0.9.0.PCBMIXM_20200916.0000.00_9.0_global_c0a9fb7059.tgz` |
| Fastboot size | **1,806,560,244 bytes** (1.68 GiB) |
| Published MD5 (fastboot) | `c0a9fb70590bc0dfc6639d9301fa7047` |

**How this was verified on 2026-12-28:**

- `HEAD` requests to Xiaomi's official file server returned HTTP 200 and the byte sizes above:
  - `https://bn.d.miui.com/V11.0.9.0.PCBMIXM/miui_HM6AGlobal_V11.0.9.0.PCBMIXM_ad95ef825f_9.0.zip`
  - `https://bn.d.miui.com/V11.0.9.0.PCBMIXM/cactus_global_images_V11.0.9.0.PCBMIXM_20200916.0000.00_9.0_global_c0a9fb7059.tgz`
- `https://cdnorg.d.miui.com/...` returned the same recovery ZIP size. `https://bigota.d.miui.com/...` returned HTTP 403 in this environment; use `bn.d.miui.com` or `cdnorg.d.miui.com`.
- The remote recovery ZIP contains `META-INF/com/android/metadata` with: `pre-device=cactus`, `post-sdk-level=28`, `post-security-patch-level=2020-08-01`, `post-build=xiaomi/cactus/cactus:9/PPR1.180610.011/V11.0.9.0.PCBMIXM:user/release-keys`, `post-build-incremental=V11.0.9.0.PCBMIXM`.
- The package `updater-script` asserts `getprop("ro.product.device") == "cactus"`.
- **Not verified yet:** the full MD5/SHA-256 of either downloaded package. The MD5 values are published by firmware archives and match the 10-character hash in the official file name. Compute both MD5 and SHA-256 locally after download.

### 2.2 Why `V11.0.9.0.PCBMIXM` is primary and `V11.0.8.0.PCBMIXM` is the alternate

`V11.0.9.0.PCBMIXM` is chosen because:

- Xiaomi's file server still serves both packages.
- Its exact metadata, boot classpath, file list, and build properties are available from a public dump of the same build (`xiaomi_cactus_dump`, branch `cactus-user-9-PPR1.180610.011-V11.0.9.0.PCBMIXM-release-keys`, commit `4b781b79332c5e0c04b08013c60dac45c0f15fb5`).
- It is the final Global MIUI 11 Android 9 stable build for this device.

**Community caveat:** XDA and 4PDA users report that flashing custom ROMs or older patches over stock `V11.0.9.0` can break camera or vendor behavior, and recommend `V11.0.8.0`. That concerns the donor's MediaTek vendor/firmware, which this port will not use. Still, lock the donor only after local extraction; if `V11.0.9.0` has missing or incompatible framework pieces, switch to `V11.0.8.0.PCBMIXM`.

| Alternate build | Verified / published data |
| --- | --- |
| `V11.0.8.0.PCBMIXM` recovery ZIP | `miui_HM6AGlobal_V11.0.8.0.PCBMIXM_2ced58d25e_9.0.zip`; **1,470,203,743 bytes**; HTTP 200 from `bn.d.miui.com`; upload date 2020-05-15 |
| `V11.0.8.0.PCBMIXM` fastboot package | `cactus_global_images_V11.0.8.0.PCBMIXM_20200509.0000.00_9.0_global_5fe1e27073.tgz` |
| Published metadata | MIUI 11, Android 9, release 2020-05-15, third-party archive lists security patch 2020-05-01; hash and full metadata not independently checked here |

### 2.3 Package contents (28 top-level ZIP entries)

The exact recovery ZIP index was read with HTTP range requests. It contains:

- Block data: `system.new.dat.br` (1,281,600,016 bytes), `vendor.new.dat.br` (150,175,492 bytes), `system.transfer.list` (12,823 bytes uncompressed), `vendor.transfer.list` (1,743 bytes uncompressed).
- Images: `boot.img` (67,108,864 bytes uncompressed), `vbmeta.img`, `preloader.img`, `preloader_emmc.img`, `preloader_ufs.img`, `lk.img`, `logo.bin`, `md1img.img`, `odmdtbo.img`, `scp.img`, `spmfw.img`, `sspm.img`, `tee.img`.
- Other: `scatter.txt`, `type.txt`, `META-INF/com/google/android/update-binary`, `updater-script`, `META-INF/com/android/metadata`, `otacert`, manifest, and signature files.

**Never use donor `boot.img`, `vbmeta.img`, preloader, `lk`, `tee`, `md1img`, `scp`, `spmfw`, `sspm`, `logo.bin`, `odmdtbo`, `scatter.txt`, or any MediaTek firmware.** The donor updater writes these to `boot`, `logo`, `odmdtbo`, `md1img`, `spmfw`, `sspm`, `tee`, `lk`, `scp`, `vbmeta`, and eMMC boot areas. None of them are compatible with the J3.

## 3. Hardware comparison

| Item | Redmi 6A (`cactus`) | Galaxy J3 2016 (`j3xnlte`, SM-J320FN) | Port impact |
| --- | --- | --- | --- |
| SoC | MediaTek Helio A22 (MT6761 / MT6762M), 4 × Cortex-A53 up to 2.0 GHz, 64-bit SoC | Spreadtrum SC9830I (SC8830 family), 4 × Cortex-A7, 32-bit | Donor vendor/MediaTek HALs and MTK framework extensions are unusable |
| GPU | IMG PowerVR GE8320 | ARM Mali-400 MP, OpenGL ES legacy path | Donor GPU libraries and effects assumptions do not transfer; use J3 graphics stack |
| RAM / storage | 2 GB or 3 GB RAM; 16 GB or 32 GB storage | 1.5 GB RAM; 8 GB storage (check unit) | MIUI must run with less memory; drop heavy services, Google apps, games, and large assets |
| Display | 5.45-inch, 720 × 1440, 18:9, 295 ppi, 320 dpi | 5.0-inch, 720 × 1280, 16:9, 320 dpi | Same density bucket; 160 px less height; overlays and assets need 16:9 work |
| Navigation | On-screen navigation / gestures | Physical navigation keys | Disable or hide on-screen gesture bar/nav bar; adapt key handling |
| Cameras | 13 MP rear + 5 MP front, MediaTek/ArcSoft camera stack | 8 MP rear + 5 MP front, legacy camera HAL1 / Spreadtrum stack | Do not copy donor camera libraries or tuning; MIUI Camera may assume 13 MP and MediaTek extensions |
| Battery | 3,000 mAh | 2,600 mAh | Power/thermal tuning must use J3 kernel/sysfs |
| Fingerprint | None | None (SM-J320FN) | No fingerprint mismatch, but remove unsupported biometric/face flows where needed |
| NFC | Not listed as a feature | Unit-dependent; base reports NFC not working on J320FN | Do not promise NFC; Mi Smart Card/payment/NFC features are out of scope initially |
| Cellular | Dual SIM, 4G/VoLTE | Single SIM on SM-J320FN; `/DD` dual-SIM variant | Hide/disable dual-SIM assumptions for single-SIM units; keep J3 RIL stack |
| Sensors | Accelerometer, proximity, compass; ambient light | Accelerometer, proximity documented; compass/gyro not confirmed | Sensor-dependent MIUI features must use J3 HAL and be tested |
| Android / MIUI | Android 9, MIUI 11 Global | Android 9 LineageOS 16 base; MIUI 11 is the target | API level matches; framework version and vendor extensions do not |

## 4. Architecture, ABI, partition layout, and image size

### 4.1 Build properties verified from the exact build

From the exact dump's `system/system/build.prop` and `README.md`:

```text
ro.build.id=PPR1.180610.011
ro.build.version.incremental=V11.0.9.0.PCBMIXM
ro.build.version.release=9
ro.build.version.sdk=28
ro.build.version.security_patch=2020-08-01
ro.build.type=user
ro.build.tags=release-keys
ro.build.fingerprint=xiaomi/cactus/cactus:9/PPR1.180610.011/V11.0.9.0.PCBMIXM:user/release-keys
ro.product.device=cactus
ro.product.model=Redmi 6A
ro.product.brand=xiaomi
ro.product.manufacturer=Xiaomi
ro.product.cpu.abi=armeabi-v7a
ro.product.cpu.abi2=armeabi
ro.product.cpu.abilist=armeabi-v7a,armeabi
ro.product.cpu.abilist32=armeabi-v7a,armeabi
ro.product.cpu.abilist64=
ro.sf.lcd_density=320
ro.miui.ui.version.code=9
ro.miui.ui.version.name=V11
ro.treble.enabled=true
```

Additional facts from the dump and package:

- **A/B device: false.** Both the public dump README and the package `scatter.txt`/`updater-script` describe one `system` and one `vendor` partition.
- **32-bit app runtime.** App ABI list is `armeabi-v7a,armeabi`; no `app_process64` was found in the dump. The only file under `system/system/lib64/` is `libskbcli.so` (4.76 MiB); there is no `vendor/lib64/`. The runtime and MIUI native libraries are 32-bit ARM.
- **Binder protocol 8.** The TrebleDroid Xiaomi table labels `cactus` as `arm (arm_binder64)`. AOSP's Android 9 GSI documentation says Android 9 does not support the legacy 32-bit binder interface: both 32-bit and 64-bit Android 9 GSIs use the 64-bit binder interface (protocol 8, 64-bit-wide wire fields). The J3 kernel defconfig sets `CONFIG_ANDROID_BINDER_IPC_32BIT=y`, which selects protocol 7. This mismatch must be resolved before donor native services can run; see [binder-decision.md](binder-decision.md), [architecture.md](architecture.md) section 5.1, and [android9-base.md](android9-base.md) section 5.

### 4.2 Partition and image sizes

Measured from the exact recovery ZIP's `system.transfer.list`, `vendor.transfer.list`, and `scatter.txt`:

| Partition / image | Donor value | Notes |
| --- | --- | --- |
| `system` partition | **2,560.0 MiB** (655,360 blocks of 4096 bytes; scatter starts at `0x7a800000`; next partition `devinfo` starts at `0x11a800000`) | J3 system partition is **2,048 MiB** |
| `system` written data | **2,395.0 MiB** (613,132 `new` blocks) | `total_blocks` header field = 625,486 blocks (2,443.3 MiB); zero blocks = 12,354 (48.3 MiB) |
| `system` compressed stream | 1,281,600,016 bytes in ZIP (`system.new.dat.br`) | Brotli-compressed block data |
| `vendor` partition | **768.0 MiB** (196,608 blocks; scatter starts at `0x4a800000`, system starts at `0x7a800000`) | J3 has **no vendor partition** |
| `vendor` written data | **297.4 MiB** (76,144 `new` blocks) | `total_blocks` field = 80,792 blocks (315.6 MiB); zero blocks = 4,648 (18.2 MiB) |
| `vendor` compressed stream | 150,175,492 bytes in ZIP (`vendor.new.dat.br`) | Not usable on J3 |
| `boot` image entry | 67,108,864 bytes uncompressed in ZIP (9,031,035 bytes compressed) | Never use donor boot image |

**Immediate size consequence:** the donor system data alone is about **347 MiB larger** than the entire J3 system partition. It is also larger than the LineageOS 16 J3 base (937.9 MiB of system data) by about 1,457 MiB. A full donor copy cannot fit; even a merged port must trim and deduplicate. See section 7 for the fit budget.

## 5. Detailed donor inventory

### 5.1 Framework, boot classpath, and resource dependencies

The exact dump has **109 top-level entries** under `system/system/framework/` (jars, APKs, `.vdex` files, `arm/` and `oat/` directories). The key integration facts are below.

**Exact boot classpath** from the dump's `system/init.environ.rc`:

```text
BOOTCLASSPATH=
/system/framework/core-oj.jar
/system/framework/core-libart.jar
/system/framework/conscrypt.jar
/system/framework/okhttp.jar
/system/framework/bouncycastle.jar
/system/framework/apache-xml.jar
/system/framework/ext.jar
/system/framework/framework.jar
/system/framework/telephony-common.jar
/system/framework/voip-common.jar
/system/framework/ims-common.jar
/system/framework/android.hidl.base-V1.0-java.jar
/system/framework/android.hidl.manager-V1.0-java.jar
/system/framework/framework-oahl-backward-compatibility.jar
/system/framework/android.test.base.jar
/system/framework/mediatek-common.jar
/system/framework/mediatek-framework.jar
/system/framework/mediatek-telephony-common.jar
/system/framework/mediatek-telephony-base.jar
/system/framework/mediatek-ims-common.jar
/system/framework/mediatek-telecom-common.jar
/system/app/miui/miui.apk
/system/app/miuisystem/miuisystem.apk

SYSTEMSERVERCLASSPATH=
/system/framework/services.jar
/system/framework/ethernet-service.jar
/system/framework/wifi-service.jar
/system/framework/com.android.location.provider.jar
```

*(The dump lists each path on one colon-separated line; it is wrapped here for readability. The final two BOOTCLASSPATH entries are MIUI APKs, not jars in `/system/framework`.)*

**Important findings:**

- This MIUI 11 Android 9 build does **not** contain `/system/framework/miui-framework.jar` or `/system/framework/miui-services.jar`. Those names are used by newer MIUI/HyperOS releases. In this donor, MIUI classes are carried by the boot entries `/system/app/miui/miui.apk` and `/system/app/miuisystem/miuisystem.apk`, with compiled boot images `system/framework/boot-miui.vdex`, `boot-miuisystem.vdex`, `boot-framework.vdex`, and files under `system/framework/arm/` and `system/framework/oat/`.
- `services.jar` and `framework.jar` also exist and differ from AOSP. Treat the donor's boot classpath as a full set; do not mix one donor jar with a different AOSP framework.
- The boot classpath includes **MediaTek jars**: `mediatek-common.jar`, `mediatek-framework.jar`, `mediatek-telephony-common.jar`, `mediatek-telephony-base.jar`, `mediatek-ims-common.jar`, `mediatek-telecom-common.jar`. These reference MediaTek services and HALs that do not exist on the J3. Their classes will need removal, replacement, or careful stubbing.

**MIUI-specific framework files observed in the exact dump:**

| File / group | Notes |
| --- | --- |
| `framework.jar`, `services.jar`, `framework-res.apk` | Core Android framework; `framework-res.apk` is 31,941,405 bytes in the dump. Must be merged/overlaid carefully; do not replace AOSP resource IDs used by J3 HAL clients |
| `framework-ext-res/framework-ext-res.apk`, `mediatek-res/` | Resource packages; MIUI resources and MediaTek resources need separation before use |
| `MiuiBooster.jar` | MIUI performance/booster classes (6,164 bytes in dump listing) |
| `miui-okhttp.jar`, `miui-update.jar`, `miuipushsdkshared.jar`, `miuistatssdkshared.jar`, `miuistatssdksharedv3.jar` | MIUI networking, update, push, and statistics libraries |
| `cloud-common-runtime.jar`, `security-device-credential-sdk.jar`, `activation.jar`, `CustomPropInterface.jar`, `log-handler.jar` | MIUI/Xiaomi cloud, credential, activation, and property helpers |
| `eventbus.jar`, `gson.jar`, `protobuf.jar`, `zxing.jar`, `picasso.jar`, `volley.jar`, `android-support-v13.jar`, `android-support-v7-recyclerview.jar`, `okhttp.jar` | Third-party support libraries shipped in framework |
| `vendor.xiaomi.hardware.misys-V1.0-java.jar`, `V2.0`, `mtdservice-V1.0`, `V1.1`, `vsimapp-V1.0` | Java stubs for Xiaomi hardware services; J3 has no matching vendor HALs |
| `mediatek-services.jar`, `mediatek-framework-net.jar`, `mediatek-ims-extension-plugin.jar`, `mtk-wifi-service.jar`, `factoryInterface.jar` | MediaTek extension jars; not portable to Spreadtrum J3 |
| `boot-framework.vdex`, `boot-miui.vdex`, `boot-miuisystem.vdex`, `boot-mediatek-*.vdex`, `arm/boot*.oat`, `arm/boot*.art` | Precompiled boot artifacts. Recompile or regenerate after any framework change; do not blind-copy donor `.oat`/`.vdex` with a different framework |

**Shared-library declarations** in `system/system/etc/permissions/platform-miui.xml` (2,018 bytes in dump) declare: `cloud-common-runtime.jar`, `MiCloudLibShared.jar`, `yellowpage-common.jar`, `miui-update.jar`, `activation.jar`, `gson.jar`, `microlog4android.jar`, `protobuf.jar`, `zxing.jar`, `android-support-v13.jar`, `android-support-v7-recyclerview.jar`, `volley.jar`, `picasso.jar`, `miuipushsdkshared.jar`, `miuistatssdkshared.jar`, `miuistatssdksharedv3.jar`, `eventbus.jar`, `security-device-credential-sdk.jar`, and `global-miui11-empty.jar`.

**Unknown to verify locally:** the dump file list does not contain `MiCloudLibShared.jar`, `yellowpage-common.jar`, or `global-miui11-empty.jar` at the declared `/system/framework/` paths. They may be optional/absent in this Global build, omitted from the dump, or resolved another way. Check the real system image before adding these declarations; a missing shared library can crash class loading even if no app uses it directly.

### 5.2 Privileged apps, allowlists, and proprietary app dependencies

The donor dump has **92 top-level `priv-app` directories**, **117 top-level `app` directories**, and **2 `data-app` directories**. `system/system/etc/permissions/privapp-permissions-miui.xml` is 34,142 bytes in the dump and defines privileged permissions for **68 entries (67 unique package names)**.

**Core MIUI platform/UI packages to evaluate first:**

| Directory | Approx. size in dump | Role / dependency notes |
| --- | --- | --- |
| `priv-app/MiuiSystemUI` | 31.1 MiB | SystemUI/status bar/notification shade/recents; links to MIUI framework and resources |
| `priv-app/MiuiHome` | 6.6 MiB | MIUI launcher (`com.miui.home` in allowlist); adapt 18:9 grid and gestures to 16:9 physical keys |
| `priv-app/Settings` | 76.2 MiB | MIUI Settings (allowlist includes `com.android.settings`); remove missing Xiaomi hardware controls |
| `priv-app/MiSettings` | 9.4 MiB | Xiaomi settings/Mi account-related UI (`com.xiaomi.misettings` in allowlist) |
| `priv-app/MiuiGallery` | 38.6 MiB | Gallery + ArcSoft/image libs in dump; camera/storage integration must use J3 APIs |
| `priv-app/MiuiCamera` | 16.1 MiB | Camera app; donor expects 13 MP and MediaTek camera extensions; J3 HAL1 is different |
| `priv-app/SecurityCenter` | 34.8 MiB | MIUI Security (`com.miui.securitycenter`); permission/privacy features depend on MIUI services; drop or stub unsupported pieces |
| `priv-app/CleanMaster` | 17.5 MiB | MIUI cleaner (`com.miui.cleanmaster`) |
| `priv-app/MiuiScanner` | 22.5 MiB | Scanner (`com.xiaomi.scanner`) |
| `priv-app/MiService` | 5.0 MiB | Services & feedback (`com.miui.miservice`); may need Xiaomi cloud/account |
| `priv-app/MiuiFreeformService` | small | Freeform windows (`com.miui.freeform`); optional |
| `app/miui` | 9.0 MiB | MIUI core APK; on boot classpath as `/system/app/miui/miui.apk` |
| `app/miuisystem` | 1.2 MiB | MIUI system APK; on boot classpath as `/system/app/miuisystem/miuisystem.apk` |
| `app/ThemeManager`, `app/ThemeModule` | 13.8 MiB + small | Theme support; local themes first, Xiaomi cloud/account later |
| `app/MiuiBluetooth`, `app/MiuiCompass`, `app/MiuiBiometric`, `app/MiuiAudioMonitor` | 9.3 / 1.3 / 11.4 / 0.2 MiB | Hardware/service coupled; replace or hide unsupported parts |

**Useful MIUI applications and tools (optional for later milestones):** `Notes`, `Calculator`, `DeskClock`, `SoundRecorder`, `FM`, `MiRadio`, `FileExplorerGlobal`, `Music`, `Weather`, `MiuiVideoPlayer`, `MiBrowserGlobal`, `MiDrop`, `GlobalMinusScreen`, `HybridPlatform`, `MiuiBugReport`, `MiuiDaemon`, `MiuiScreenRecorder`, `Updater`. These are lower priority than booting SystemUI, launcher, Settings, Gallery, and a working base.

**Third-party/Google apps that inflate the image and are not required for MIUI core:** the exact dump includes Google/third-party preloads. Approximate dump sizes from the file list:

| App | Size (MiB) | App | Size (MiB) |
| --- | ---: | --- | ---: |
| `Velvet` | 120.4 | `MiBrowserGlobal` | 100.2 |
| `GmsCore` | 76.0 | `Chrome` | 68.8 |
| `Photos` | 58.4 | `MiuiVideoPlayer` | 51.9 |
| `LatinImeGoogle` | 48.6 | `YouTube` | 40.6 |
| `Maps` | 39.5 | `Phonesky` | 33.8 |
| `Drive` | 32.2 | `HybridPlatform` | 29.9 |
| `GoogleTTS` | 24.2 | `Gmail2` | 24.2 |
| `Duo` | 24.0 | `Videos` | 21.1 |
| `MMIGroup` | 18.9 | `MiRadio` | 16.8 |
| `AndroidPlatformServices` | 14.5 | `talkback` | 12.1 |
| `MiLinkService2` | 10.9 | `MiDrop` | 10.5 |
| `MiPicks` | 10.5 | `Wellbeing` | 9.7 |
| `MiuiBugReport` | 9.3 | `GameCenterGlobal` | 8.6 |
| `GooglePackageInstaller` | 8.6 | `XiaomiAccount` | 7.3 |
| `CloudService` | 7.0 | `MSA-Global` | 5.3 |

Summing the selected Google/GMS set in the dump gives about **673 MiB**. Removing these from a port is the largest single space saver and also removes services that are not needed for a LineageOS-based MIUI bring-up.

**Xiaomi account, cloud, and hardware-coupled apps:** `XiaomiAccount`, `XiaomiServiceFramework`, `CloudService`, `MiCloudSync`, `CloudBackup`, `RtMiCloudSDK`, `FindDevice`, `MiDrive`, `XiaomiSimActivateService`, `VsimCore`, `PaymentService`, `InMipay`, `IdMipay`, `MiDrop`, `MiLinkService2`, `MSA-Global`, `MiuiDaemon`, and `GameCenterGlobal`. These expect Xiaomi accounts, cloud endpoints, signatures, or Xiaomi vendor HALs (`vendor.xiaomi.hardware.*`). Drop them for first bring-up and document any later partial support.

**MediaTek-coupled apps/services:** `MtkTeleService`, `MtkTelecom`, `MtkMmsService`, `MtkMediaProvider`, `MtkBrowser`, `MtkGallery2`, `MtkCarrierConfig`, `EngineerMode`, `MTKLogger`, and related components. Keep the J3/LineageOS telephony and media stack; do not copy MediaTek vendor libraries to make these run.

### 5.3 Native library inventory and ABI requirements

**Verified from the exact dump file list:**

- The runtime and libraries are **32-bit ARM**. `system/system/lib/` holds 32-bit ARM libraries; there is no `app_process64` and no `vendor/lib64/`. The only file under `system/system/lib64/` is `libskbcli.so` (4.76 MiB).
- System MIUI-named libraries observed:
  - `system/system/lib/libmiuinative.so` (88,072 bytes in dump list)
  - `libmiuiclassproxy.so` (218,292 bytes)
  - `libmiuidiffpatcher.so` (93,288 bytes)
  - `libmiuiimageutilities.so` (15,996 bytes)
  - `libmiui_security.so` (20,328 bytes)
  - `libmiui_chromium_support.so` (20,112 bytes)
  - `libMiuiBluetooth.so` (13,504 bytes)
  - `libMiuiGalleryNSGIF.so` (54,808 bytes)
- App-local libraries observed include `system/system/app/miui/lib/arm/libmiuinative.so`, `libmiuiclassproxy.so`, `libmiuidiffpatcher.so`, and `libmiuiimageutilities.so`; Gallery and other apps also carry app-local `.so` files.
- **Xiaomi vendor HAL libraries** in `vendor/lib/`: `vendor.xiaomi.hardware.misys@1.0.so`, `misys@2.0.so`, `mtdservice@1.0.so`, `mtdservice@1.1.so`, `mtdservice@1.2.so`, `vsimapp@1.0.so`, plus `vendor/lib/hw/vendor.xiaomi.hardware.misys@1.0-impl.so` and `@2.0-impl.so`. These match the Java wrapper jars but have no J3 counterpart. Do not copy them; features that require them must be dropped or stubbed.
- **MediaTek and ArcSoft vendor libraries** are present in large numbers (camera tuning, `libarcsoft_beautyshot.so` 30 MB, `libPVROCL.so` 19.3 MB, MediaTek radio/camera/audio HIDL libraries). They are tied to the donor's MT6765 hardware and must not be copied.
- Core J3 libraries that the donor also ships include `libbinder.so`, `libhwui.so`, `libEGL.so`, `libGLESv2.so`, `libc++.so`, `libandroid_runtime.so`, `libart.so`, and others. **Never overwrite J3 copies with donor copies.** Binder protocol, graphics drivers, and HAL interfaces are J3-specific.

**Still unknown until local extraction:** the `DT_NEEDED` list, `SONAME`, exported symbols, and exact architecture flags of every donor `.so` and framework jar. On the build host, run `readelf -h -d` and `file` on every donor `.so`, compare SONAMEs against the J3 base, and record each collision as keep-J3, add, replace, or drop.

### 5.4 Signing and shared-UID requirements

- The donor is a `user`/`release-keys` build. Its system apps are signed with Xiaomi's release keys. The build uses privileged apps (`priv-app/`) and shared UIDs such as `android.uid.system`.
- `privapp-permissions-miui.xml` allowlists 68 entries (67 unique packages), including `com.android.systemui`, `com.android.settings`, `com.android.phone`, `com.miui.home`, `com.miui.gallery`, `com.miui.securitycenter`, `com.miui.player`, `com.miui.video`, `com.miui.weather2`, `com.miui.backup`, `com.miui.cleanmaster`, `com.miui.freeform`, `com.miui.packageinstaller`, `com.xiaomi.misettings`, `com.xiaomi.scanner`, `com.xiaomi.finddevice`, `com.miui.miservice`, and others.
- Android's package manager requires APKs that share a UID or use signature-level permissions to share a signing certificate. The J3 LineageOS 16 base is built with `test-keys`. Xiaomi's private platform key is not available and must not be obtained or misused.
- **Options and consequences:**
  1. **Re-sign the whole selected MIUI app set with one new platform key and use that key for the port's platform.** This can preserve signature matching among re-signed components, but changes app identities, breaks trust with untouched Xiaomi-signed packages, prevents MIUI OTA updates, and may fail MIUI's internal signature/authorization checks. It also moves the port away from Xiaomi's real signature chain.
  2. **Keep original APKs and add signature-check bypasses.** This weakens security and can break MIUI services; it is not acceptable for a release and must not be hidden behind permissive SELinux.
  3. **Use only unprivileged or independently signed components.** This may lose core MIUI behavior (SystemUI, Settings, launcher) and likely cannot meet the genuine MIUI goal.
- **Current decision:** keep the signature strategy **open** until a one-app prototype is tested on the J3 base. Record the exact failure (`INSTALL_FAILED_SHARED_USER_INCOMPATIBLE`, signature permission denial, or MIUI check failure) before choosing. Local extraction must record signing certificate digests for every candidate APK (`apksigner verify --print-certs`). Do not disable the Android 9 privileged-permission allowlist globally.

### 5.5 Permissions, init, and configuration files

Exact dump files observed (use as references, not wholesale imports):

- Permissions: `system/system/etc/permissions/platform-miui.xml`, `privapp-permissions-miui.xml`, `com.miui.okhttp.xml`, `vendor.xiaomi.hardware.misys-V1.0-java-permission.xml`, `misys-V2.0-java-permission.xml`, `mtdservice-V1.0/V1.1-java-permission.xml`, `vsimapp-V1.0-java-permission.xml`, `facebook-miui.xml`.
- Init/config: `system/init.miui.rc`, `system/init.miui.cust.rc`, `system/init.miui.early_boot.sh`, `system/init.miui.post_boot.sh`, `system/init.miui.nativedebug.rc`, `system/init.miui.google_revenue_share.rc`, `system/init.miui.google_revenue_share_v2.rc`, `system/system/etc/miui_feature/default.conf`, `lite.conf`, `system/system/etc/sysconfig/miui_whitelist.xml`, `com.miui.core.config.xml`. These must be reduced to narrow J3 services/triggers with reviewed SELinux rules. Do not import donor init or SELinux policy as a whole.
- Other config: `system/system/etc/ld.config.28.txt`, `llndk.libraries.28.txt`, `public.libraries.txt`, `media_profiles.xml`, `mixer_paths`-style audio configs (MediaTek-specific), `screen_light.xml`, `preloaded-miui-classes`. Compare with the J3 Android 9 base before changing anything.

### 5.6 Resource and display compatibility

| Area | Donor Redmi 6A | J3 SM-J320FN | Required adaptation |
| --- | --- | --- | --- |
| Resolution / aspect | 720 × 1440, 18:9 | 720 × 1280, 16:9 | Overlays for heights, rows, grids, cards; test notifications, Control Center, recents, lock screen, launcher, Settings |
| Density | 320 dpi | 320 dpi | Same density bucket, so drawable selection mostly matches; no mass resizing needed |
| Navigation | Gesture bar / on-screen navigation; no physical keys | Physical menu/home/back keys | Disable/hide gesture bar and on-screen nav; check key handling and screen height |
| Cutout | None | None | No cutout overlays needed; remove any donor cutout settings if present |
| Wallpapers / boot animation | 18:9 and donor art | 16:9 720 × 1280 | Crop/replace wallpapers and boot animation; test with J3 legacy graphics path |
| Fonts | 242 files, 86.8 MiB in dump, including `MiLanProVF.ttf` (18.8 MiB), `MiuiEx-*`, Noto fonts, and `NotoSerifCJK-Regular.ttc` (23.6 MiB) | Smaller storage/RAM budget | Select MIUI fonts + needed Noto subsets; measure glyph coverage, memory, and boot time |
| Theme assets | `system/system/media/theme/` 197 files, 39.9 MiB in dump; plus wallpapers | 8 GB phone, 1.5 GB RAM | Start with core MIUI visual assets; trim unused icons/wallpapers/precust themes |
| Camera UI | 13 MP rear, 5 MP front; donor camera/AI features | 8 MP rear, 5 MP front; legacy HAL1 | Hide unsupported lenses/modes/resolutions; verify preview, photo, video, flash, front camera |
| Navigation / dual SIM | Donor dual SIM; on-screen gestures | Single SIM on SM-J320FN; `/DD` dual-SIM variant | Hide unsupported SIM controls for single-SIM units; keep J3 telephony UI integration |

**Provisional conclusion:** resources are close enough to adapt with overlays, not a wholesale redesign. Both use 320 dpi and 720-pixel width. The main UI risk is vertical layout and removing gesture/navigation assumptions, not density conversion.

## 6. Integration risk summary

| Risk | Severity | Evidence | Required action |
| --- | --- | --- | --- |
| Binder protocol: J3 uses protocol 7 (32-bit wire fields); donor is `arm_binder64` (protocol 8, 64-bit-wide wire fields) | **Critical** | J3 defconfig (`CONFIG_ANDROID_BINDER_IPC_32BIT=y`); TrebleDroid; Android 9 GSI documentation | Implement and test protocol 8 on the 32-bit ARM kernel/userspace, or use the documented fallback, before importing MIUI native services. See [binder-decision.md](binder-decision.md). |
| System size: donor data 2,395.0 MiB vs J3 2,048 MiB | **Critical** | Remote transfer-list and scatter measurement | Use Option B merge, trim Google/optional apps, measure every build against the budget |
| Platform signature / shared UID mismatch | **Critical** | Xiaomi `release-keys`; 67-package privapp allowlist; J3 base uses test-keys; AOSP signing rules | Prototype with one privileged app; record the exact result and pick a documented strategy |
| MediaTek and Xiaomi hardware dependencies | High | `mediatek-*.jar`, `vendor.xiaomi.hardware.*`, MediaTek HALs; no matching J3 hardware | Remove, replace, or stub; never copy donor HALs |
| Missing or uncertain shared-library targets | Medium-High | `MiCloudLibShared.jar`, `yellowpage-common.jar`, `global-miui11-empty.jar` declared but absent from the dump file list | Verify against the real extracted image; add only required libraries or remove stale declarations |
| Android 9 system-as-root / separate vendor vs J3 legacy layout | High | Donor uses separate `system`/`vendor`; J3 has one `system` and no vendor partition | Keep J3 layout; map any needed donor system paths carefully; never copy donor vendor |
| 1.5 GB RAM, Cortex-A7, Mali-400 | High | Hardware specification; donor has 2/3 GB RAM, Cortex-A53, PowerVR GE8320 | Drop heavy Google/cloud/theme services; measure boot time, memory, launcher reloads, and UI animation |
| Camera and audio stack differences | Medium-High | Donor MediaTek/ArcSoft camera and audio; J3 Spreadtrum legacy HAL1/TinyALSA | Test J3 base first; adapt MIUI apps to Android APIs; keep J3 hardware libraries |
| 18:9 assets on 16:9 screen | Medium | 720 × 1440 donor vs 720 × 1280 J3; same 320 dpi | Overlay heights, grids, wallpapers, boot animation; hide gesture navigation |
| Legal restriction on redistribution | **Critical for release** | Xiaomi OS User Agreement clauses 2.2, 2.3; NOTICE | Keep donor files out of Git; no public ROM with Xiaomi proprietary files without written permission |

## 7. Fit plan and size budget

### 7.1 Recommended path: merge selected MIUI pieces into the J3 Android 9 base (Option B)

Do **not** copy the whole donor system. Start from the reproducible LineageOS 16 J3 base (measured **937.9 MiB** of system data), then add a minimal MIUI subset. This preserves J3 hardware support and avoids MediaTek base files.

| Budget item | Size | Basis |
| --- | ---: | --- |
| J3 system partition | **2,048 MiB** | J3 `BoardConfigCommon.mk` / fstab (build-time value; verify on phone) |
| J3 Android 9 base system data | 937.9 MiB | Base ROM transfer-list measurement |
| **Planning ceiling for final system data** | **1,850 MiB** | Engineering target, leaving about 198 MiB below the 2,048 MiB partition for filesystem overhead, block allocation, and safety margin |
| Available headroom for MIUI additions | **about 912 MiB** | 1,850 − 937.9 MiB |
| Candidate MIUI core apps (dump sum of 28 core dirs) | **about 378 MiB** | Exact dump file-list sum; approximate, not a built image measurement |
| `framework-res.apk` | 30.5 MiB | Exact dump file list |
| MIUI/selected font + theme assets | 40–90 MiB | Dump has 86.8 MiB fonts and 39.9 MiB theme assets; select a subset |
| MIUI framework jars, boot vdex/oat, permissions, init, small libraries | **estimate 150–300 MiB** | Dump file-list sizes for several framework jars are unreliable; measure on build host |
| **Estimated MIUI addition total** | **about 600–800 MiB** | Sum of the three estimates above; must be replaced with measured payload sizes |
| **Estimated final system data** | **about 1,538–1,738 MiB** | Base + addition; inside the 1,850 MiB planning ceiling if optional apps stay out |

**Provisional judgement:** a minimal MIUI core can likely fit in the 2,048 MiB partition on top of the J3 base **if** the port drops Google/GMS apps, cloud/account apps, game services, extra browsers/video apps, and unused media. This is an estimate, not a measured build. Add a build-time size report before any flash.

### 7.2 If the team instead starts from the full donor system (Option A)

- Full donor written system data is **2,395.0 MiB**. To reach the 1,850 MiB target, remove at least **545 MiB**; just to fit the raw partition requires at least **347 MiB** removed before any J3 additions.
- Removing the selected Google/GMS set saves about **673 MiB** in the dump file list, which is enough to cover the raw overage by itself. Also remove `MiBrowserGlobal` (100.2 MiB), `MiuiVideoPlayer` (51.9 MiB), `GlobalMinusScreen` (31.5 MiB), `HybridPlatform` (29.9 MiB), `MMIGroup` (18.9 MiB), `MiRadio` (16.8 MiB), `XiaomiAccount`/cloud apps, `MSA-Global`, MediaTek-only apps, and unused fonts/themes.
- Option A still carries MediaTek framework jars, donor boot artifacts, donor vendor assumptions, and a much larger framework merge risk. It is **not recommended** for first bring-up.

### 7.3 Removal order (least risky first)

1. Google/GMS and third-party preloads: `Velvet`, `GmsCore`, `Phonesky`, `Chrome`, `Photos`, `YouTube`, `Maps`, `Drive`, `Gmail2`, `Duo`, `Videos`, `LatinImeGoogle`, `GoogleTTS`, `talkback`, `Wellbeing`, and related.
2. Xiaomi cloud/account/payment/game apps and services that need Xiaomi servers or keys: `XiaomiAccount`, `XiaomiServiceFramework`, `CloudService`, `MiCloudSync`, `CloudBackup`, `RtMiCloudSDK`, `FindDevice`, `MiDrive`, `XiaomiSimActivateService`, `VsimCore`, `PaymentService`, `InMipay`, `IdMipay`, `MSA-Global`, `GameCenterGlobal`, `MiLinkService2`, `MiPicks`, `MMIGroup`, `MiuiDaemon`, `MiuiBugReport`.
3. MediaTek-only apps and vendor-dependent components (list in section 5.2).
4. Optional MIUI apps and extras not required for boot: `MiuiVideoPlayer`, `MiBrowserGlobal`, `MiRadio`, `Music`/`Music2`, `FM`, `MiDrop`, `HybridPlatform`, `WallpaperBackup`, `LiveWallpapersPicker`, `TouchAssistant`, `MiuiScreenRecorder`, `Joyose`.
5. Unused fonts, Noto subsets, themes, wallpapers, ringtones, boot animations, and non-English locale resources. Keep only the selected languages and core MIUI fonts.
6. Only if still over budget: trim optional core apps or assets; do **not** resize J3 partitions without a verified PIT/backup plan. Treat repartition as a last resort.

### 7.4 Hard gates before integration

- Reproducible J3 Android 9 base boots and passes the base smoke test.
- Binder decision is implemented and tested, or an alternative is approved.
- Locally extracted donor inventory, collision report, and measured size report exist (not committed to Git).
- Signature prototype result is documented.
- Legal review approves the intended use; no public ROM distribution of Xiaomi files without permission.

## 8. Items still requiring local firmware extraction on the build host

The audit could not download or unpack the proprietary image. The following must be done locally in a directory outside Git:

1. **Download and verify packages.** Download the recovery ZIP from Xiaomi's server, compute `md5sum` and `sha256sum`, and compare the MD5 with `ad95ef825f5c37cbf41869986a705467` (filename prefix `ad95ef825f`). Do the same for the fastboot package (`c0a9fb70590bc0dfc6639d9301fa7047`). Record hashes and tool versions in a local file, not in Git.
2. **Extract block data.** Decompress `system.new.dat.br` and convert it with `system.transfer.list` (for example with `brotli` and a transfer-list converter such as `sdat2img`), then mount or inspect the ext4 image read-only. Do the same for `vendor` only to inventory it; do not use vendor on J3.
3. **Verify the exact build properties and boot classpath.** Confirm `build.prop`, `init.environ.rc`, `SYSTEMSERVERCLASSPATH`, `ro.product.cpu.abilist*`, `ro.treble.enabled`, and MIUI version values against section 4.1.
4. **Inventory every file.** Produce a local `donor-inventory.tsv` with path, size, SHA-256, file type, and ABI (for ELF). Count APKs, JARs, `.so` files, `.vdex`/`.oat` files, fonts, themes, and permission XMLs. Keep this inventory local; only aggregate findings and non-proprietary summaries go into Git.
5. **Framework/java audit.** List classes in `framework.jar`, `services.jar`, `miui.apk`, `miuisystem.apk`, and other selected jars; find duplicate classes against the J3 base; verify whether the three missing `platform-miui.xml` targets exist or are needed; check whether `miui.apk` and `miuisystem.apk` depend on MediaTek classes.
6. **Native-library audit.** Run `readelf -h -d` and `file` on every `.so` in `system/lib`, `system/framework` app libs, and any selected APK's `lib/arm/`; produce a SONAME collision report against the J3 base; identify unresolved `DT_NEEDED` libraries (especially MediaTek and Xiaomi HALs).
7. **App/signature audit.** For every candidate APK, record package name, version, shared UID, requested permissions, and signing certificate digests (`apksigner verify --print-certs`); identify which packages are in `privapp-permissions-miui.xml`; list which are platform-signed with the same Xiaomi certificate and which share `android.uid.system`.
8. **Resource audit.** Extract `framework-res.apk`, `framework-ext-res`, and selected app resources with `aapt2 dump resources`/`aapt dump badging`; list 18:9-specific layouts, dimensions, drawables, wallpapers, boot animation, and fonts that conflict with 720 × 1280 or 1.5 GB RAM.
9. **Measure the actual payload.** Rebuild the selected system payload and report exact ext4 image size, block count, and free space in the 2,048 MiB partition. Replace the estimates in section 7 with measured numbers.
10. **Compare `V11.0.8.0.PCBMIXM` if needed.** Download and verify the alternate ZIP; compare framework, permissions, resource, and app inventories. Lock the donor build only after this comparison and the size/signature checks.

## 9. Verified facts, estimates, and unknowns

| Category | Verified / documented | Estimate / unknown |
| --- | --- | --- |
| Firmware identity | V11.0.9.0.PCBMIXM fingerprint, SDK 28, security patch, package sizes, package entries, updater device assertion | Full package MD5/SHA-256; exact certificate digests; exact content of all APKs/jars |
| Hardware | Redmi 6A specs and J3 specs from official/credible pages and project docs | Actual J3 unit sensors/NFC/partition sizes; exact MIUI resource behavior on Mali-400 |
| ABI / binder | Donor app ABI is 32-bit ARM only; A/B false; J3 kernel uses binder protocol 7 | Binder protocol-8 implementation and test result; exact MIUI native-service ABI behavior |
| Partitions / size | Donor system partition 2,560 MiB; written system data 2,395.0 MiB; vendor 768 MiB / 297.4 MiB; J3 system 2,048 MiB | Final port image size; ext4 overhead; real partition sizes on the J3 unit |
| Framework | Exact boot classpath; MIUI boot APKs; absence of `miui-framework.jar`/`miui-services.jar`; MediaTek jars; 109 framework entries | Class-level dependencies, duplicate classes, missing library behavior, and whether MIUI component checks reject re-signing |
| Apps | Exact package/directory inventory and dump sizes | Which apps can boot or function without Xiaomi services, MTK extensions, or signatures |
| Resources | 320 dpi both; 720 × 1440 18:9 vs 720 × 1280 16:9; font/theme sizes | Exact overlay list, visual issues, memory use, and boot animation compatibility |
| Legal | Xiaomi agreement restricts copying, modification, installing on non-Xiaomi devices, and distribution without permission | Any permission grant or local legal review outcome |

## 10. Sources

Checked on 2026-12-28 unless noted.

- Xiaomi Redmi 6A FAQ (specifications): https://www.mi.com/global/support/faq/details/KA-07656
- Xiaomi India Redmi 6A specifications: https://www.mi.com/in/redmi-6a/specs
- GSMArena Redmi 6A specifications: https://www.gsmarena.com/xiaomi_redmi_6a-9217.php
- XiaomiFirmware Redmi 6A firmware list: https://xiaomifirmware.com/firmware/cactus
- XiaomiFirmware V11.0.9.0.PCBMIXM page: https://xiaomifirmware.com/firmware/cactus/v11-0-9-0-pcbmixm/
- Droid-Developers Redmi 6A archive: https://droid-developers.com/firmware/redmi/redmi-6a
- Official Xiaomi recovery ZIP: https://bn.d.miui.com/V11.0.9.0.PCBMIXM/miui_HM6AGlobal_V11.0.9.0.PCBMIXM_ad95ef825f_9.0.zip
- Official Xiaomi fastboot package: https://bn.d.miui.com/V11.0.9.0.PCBMIXM/cactus_global_images_V11.0.9.0.PCBMIXM_20200916.0000.00_9.0_global_c0a9fb7059.tgz
- Official Xiaomi alternate recovery ZIP (V11.0.8.0): https://bn.d.miui.com/V11.0.8.0.PCBMIXM/miui_HM6AGlobal_V11.0.8.0.PCBMIXM_2ced58d25e_9.0.zip
- Public dump of exact `V11.0.9.0.PCBMIXM` build (file list and properties only used here): https://github.com/Mediatek-leaks/xiaomi_cactus_dump/tree/cactus-user-9-PPR1.180610.011-V11.0.9.0.PCBMIXM-release-keys
- TrebleDroid Xiaomi device table (cactus = arm_binder64, A-only): https://github.com/TrebleDroid/treble_experimentations/wiki/Xiaomi
- Android 9 GSI documentation (64-bit binder interface; system-as-root): https://source.android.com/docs/core/tests/vts/gsi
- XDA Redmi 6A GSI thread (architecture/vendor notes): https://xdaforums.com/t/installing-a-generic-system-image-gsi-on-redmi-6a.3876728
- XDA custom ROM thread (11.0.9.0 compatibility caveat): https://xdaforums.com/t/rom-unofficial-cactus-custom-roms-by-megafon929.4242535
- Xiaomi Operating System User Agreement: https://terms.miui.com/
- MIUI 11 Security and Privacy White Paper (signing and app checks): https://cdn.cnbj1.fds.api.mi-img.com/miui11-homepage/files/MIUI11privacy-white-paper-0436e73b0c.pdf
- AOSP app signing (`Sign builds for release`): https://source.android.com/docs/core/ota/sign_builds
- AOSP APK signing (shared UID and signatures): https://source.android.com/docs/security/features/apksigning
- AOSP privileged permission allowlist: https://source.android.com/docs/core/permissions/perms-allowlist
- Project documents: [donor-research.md](donor-research.md), [android9-base.md](android9-base.md), [architecture.md](architecture.md), [binder-decision.md](binder-decision.md), [hardware.md](hardware.md), [compatibility.md](compatibility.md), [NOTICE](../NOTICE)
