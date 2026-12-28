# SM-J320FN hardware and original firmware

Research checked: **2026-12-28**.

**Evidence level: documentary only.** Public specifications, firmware pages, and the `j3xnlte` source trees agree on the points below. This project has no physical phone, so it has not run `getprop`, opened a case, or read the phone's partition table. Run the checks in [On-device verification](#on-device-verification) on the actual SM-J320FN before development.

## 1. Correction to the project brief

The original brief listed "Samsung Exynos 3475", "Mali-T720", and "Android 5.1.1 / 6.0.1 depending on firmware".

| Item | Brief said | Verified position | Effect on the project |
| --- | --- | --- | --- |
| SoC | Samsung Exynos 3475 | **Spreadtrum SC9830I** (also written SC9830A or in the SC8830 family) for SM-J320FN | Do not use Exynos 3475 trees, kernels, or blobs. The platform name in the Android 9 tree is `sc8830`. |
| GPU | Mali-T720 | **ARM Mali-400 MP** | Use the legacy Mali-400 (Utgard) driver stack. Do not use Mali-T720/T-series drivers. |
| Original Android | 5.1.1 or 6.0.1 | **Android 5.1.1 (Lollipop) with TouchWiz** shipped on the international SM-J320FN. The 6.0.1 factory software belongs to other J3 (2016) variants, not this European model. | The stock base to back up is Android 5.1.1. The custom Android 9 base is a separate community port. |
| Codename | j3xnlte | **`j3xnlte` for SM-J320FN** | Correct. Some TWRP and build files group SM-J320FN/F/G/M as `j3xlte`; use the `j3xnlte` target and the exact model check in the ZIP installer. |

The Exynos 3475 / Mali-T720 combination is real, but it belongs to **North American** J3 (2016) variants such as SM-J320A, SM-J320P, and related carrier models. Firmware and boot images from those phones are not interchangeable with the SM-J320FN.

## 2. Verified specification table

| Item | Position | Evidence and confidence |
| --- | --- | --- |
| Marketing name | Samsung Galaxy J3 (2016) | Public specification pages. High. |
| Model | SM-J320FN (Europe). A dual-SIM SM-J320FN/DD also appears in databases. | PhoneDB, GSMArena. High for SM-J320FN; **check the label under the battery** to see if the unit is single-SIM or `/DD`. |
| Codename | `j3xnlte` | LineageOS 16 build properties and device tree. High. |
| SoC | Spreadtrum SC9830I, 28 nm, 32-bit | postmarketOS wiki, PhoneDB, and the device trees (`TARGET_BOOTLOADER_BOARD_NAME := SC9830I`). High. Some pages say SC9830A or SC8830A. This is the same 32-bit Cortex-A7 platform family; the Android build uses the `sc8830` board name. |
| CPU | 4 × ARM Cortex-A7, up to 1.5 GHz, ARMv7-A with NEON | Multiple specification pages and `TARGET_CPU_VARIANT := cortex-a7`, `TARGET_ARCH_VARIANT := armv7-a-neon`. High. |
| GPU | ARM Mali-400 MP (some pages say MP2) | postmarketOS, PhoneDB, GSMArena, and the kernel's `CONFIG_MALI400=m` module. High for Mali-400 MP; the exact MP1/MP2 count needs an on-device GPU query. |
| Architecture | 32-bit ARM (`armeabi-v7a` / `armeabi`) | Android 9 base build properties: `ro.product.cpu.abilist=armeabi-v7a,armeabi`, `abilist64` empty. High. |
| RAM | 1.5 GB LPDDR3 | GSMArena, PhoneDB, postmarketOS, and the Android 9 thread. High. Check with `/proc/meminfo`. |
| Storage | 8 GB eMMC (some family pages list 16 GB; not confirmed for SM-J320FN) | postmarketOS and PhoneDB list 8 GB. **Check the actual unit.** |
| Display | 5.0-inch, 720 × 1280, Super AMOLED, 16:9, density 320 dpi | Device tree uses `720x1280`; system properties set `ro.sf.lcd_density=320`. High. |
| Rear camera | 8 MP, autofocus, LED flash; sensor name in the J3 tree is `s5k4h5yc_mipi` | Device tree, specification pages. Sensor name is source-level evidence; the physical module can vary by revision. Verify with a camera test. |
| Front camera | 5 MP; sensor name `s5k5e3yx_mipi` | Same note as rear camera. |
| Battery | 2,600 mAh, removable | Specification pages. High. |
| SIM | Single micro-SIM on SM-J320FN; `/DD` variant has two | PhoneDB/GSMArena. **Check the unit.** |
| Cellular | 2G/3G/4G LTE, category 4, dependent on region and carrier | Specification pages. The base tree includes Samsung/Spreadtrum RIL blobs and a dual-SIM RIL shim. |
| Wi-Fi | 802.11 b/g/n, 2.4 GHz, Wi-Fi Direct/hotspot | Specification pages; device tree uses the Spreadtrum `sc2341` WLAN and `sprdwl.ko`. |
| Bluetooth | 4.0/4.1 with A2DP (sources differ) | Specification pages; the device tree uses the Spreadtrum Marlin WCN Bluetooth stack. Verify the exact version with the stock UI or a Bluetooth scan. |
| GPS | Supported by the hardware | The Android 9 base author reports GPS **not working** on the port. See [compatibility.md](compatibility.md). |
| NFC | Unclear by unit/region; some J3 (2016) units have NXP PN548 | J3 tree includes PN548/NQ NFC support and an optional FN firmware blob. The Android 9 base author lists NFC as **not working on J320FN**, and TWRP notes say the NFC chip may or may not be fitted. Do not promise NFC. |
| FM radio | Spreadtrum SC2331 combo tuner is reported present | A user report in the Android 9 XDA thread says the tuner scans but has no audio path. Treat FM audio as unverified and probably broken on the base. |
| Sensors | Accelerometer and proximity sensor are documented. Compass/gyroscope support is not confirmed. | Device tree permissions/init expose accelerometer, proximity, and magnetic sensor nodes, but that does not prove a magnetometer is fitted. **Verify with a sensor listing app or `dumpsys sensorservice`.** |
| USB / charging | Micro-USB 2.0, 5 V charging, 3.5 mm headset jack | Specification pages; device init scripts expose USB gadget, charger, headset, and battery nodes. |
| Bootloader | Samsung stock bootloader, Download (Odin) mode, OEM unlock switch | TWRP thread and J3 guides. Unlocking/editing firmware can trip Knox and void warranty. |
| Recovery | Unofficial TWRP 3.7.0-9.0 for `j3xlte` group (includes SM-J320FN) | XDA TWRP thread, device tree `NotNoelChannel/twrp_device_samsung_j3xnlte`. Not tested by this project. |
| Original OS | Android 5.1.1 Lollipop, TouchWiz | postmarketOS, GSMArena international listing, Lineage build fingerprint (`j3xnltexx-user 5.1.1 LMY47V J320FNXXU0ARB1`). High. |

## 3. What the source tree tells us

The pinned Android 9 device trees show these hardware blocks. This is useful because it separates **J3-specific parts that must stay** from Xiaomi donor parts.

- **Kernel:** Linux 3.10.100, 32-bit ARM, `j3xnlte_lineage_defconfig`, Spreadtrum SC8830 machine support, six J3XN LTE device-tree revisions (`rev00`–`rev05`), Mali-400 as a module, Spreadtrum WLAN module `sprdwl.ko`.
- **Display/graphics:** Mali-400 Utgard, Spreadtrum hardware composer (`hwcomposer.sc8830`), gralloc (`gralloc.sc8830`), ION memory heap, framebuffer zero-copy path, triple buffering, 720×1280 panel.
- **Audio:** generic audio with TinyALSA, `audio.primary.sc8830`, Spreadtrum codec/effects, call and FM routing in init scripts. Audio policy and modem routing are device-specific.
- **Camera:** legacy camera HAL1 (`TARGET_HAS_LEGACY_CAMERA_HAL1`), Spreadtrum camera provider 2.4 with a compatibility SDK override, Samsung sensor names, flash control, ZSL, and third-party 3A libraries from the vendor blob tree.
- **Telephony:** Samsung/Spreadtrum RIL blobs (`libsec-ril.so`, `libsec-ril-dsds.so`, `rild`, modem daemons), shims for protobuf and GPS, IMS libraries, SIM and modem firmware partitions (`l_modem`, `l_ldsp`, `l_gdsp`, `nvitem`, etc.). These are not portable to a Xiaomi device and must stay from the J3 side.
- **Connectivity:** Spreadtrum WCN combo (`sc2341` Wi-Fi, Marlin Bluetooth, FM), MAC loader, WPA supplicant with the Spreadtrum private driver command library, Bluetooth UART/GPIO setup, WCN firmware and NV data.
- **Sensors:** Samsung sensor HAL (`sensors.sc8830.so`) and sysfs-based accelerometer/proximity nodes.
- **Storage/charger:** eMMC with `sdio_emmc/by-name` partition links, F2FS/ext4 support, Samsung charger binary and a battery power-supply driver with custom sysfs nodes.
- **NFC:** NXP PN548/NQ HAL and JNI, with an optional firmware file from the FN stock system.
- **SELinux:** enforcing policy with device-specific domains and `SELINUX_IGNORE_NEVERALLOWS` in the build tree. The latest common commit is titled "sharkls: sepolicy: make SELinux enforcing work".

## 4. Partition layout from the build tree

These values are from the pinned `BoardConfigCommon.mk` and recovery fstab. They are **build-time sizes, not a live partition read**. Confirm them on the phone before planning any resize.

| Partition / mapping | Size or path | Notes |
| --- | --- | --- |
| `KERNEL` / boot | 20,971,520 bytes (20 MiB) | Contains kernel, ramdisk, and separate DTB image on this platform. |
| `RECOVERY` / recovery | 20,971,520 bytes (20 MiB) | TWRP target. |
| `SYSTEM` / system | 2,147,483,648 bytes (**2,048 MiB**) | Main system image. This is the key size limit for MIUI. |
| `CACHE` / cache | 209,715,200 bytes (200 MiB) | ext4/F2FS. |
| `userdata` / data | 5,272,223,744 bytes (~4.91 GiB) | Build reserve for encryption. Real size depends on the 8 GB eMMC layout. |
| `PERSIST` / persistent | 10,485,760 bytes (10 MiB) | Do not wipe. |
| `HIDDEN` | mount to `/preload` | Carrier/preload apps from stock; custom ROMs may ignore it. |
| `efs`, `prodnv`, `PERSDATA`, `l_modem`, `l_ldsp`, `l_gdsp`, `pm_sys`, `l_warm`, `l_fixnv2` | fstab entries | Critical device data. Back up `efs`, `prodnv`, `PERSDATA`, and modem partitions before flashing. |
| `vendor`, `product`, `system_ext`, `super` | **Not present** in the device tree fstab or BoardConfig | The base uses the legacy layout: vendor files install into `/system/vendor` and `/system/lib`. There is no dynamic `super` partition. |

The Redmi 6A MIUI 11 donor does have separate `system` and `vendor` images, and its system data alone is larger than 2,048 MiB. See [donor-research.md](donor-research.md).

## 5. On-device verification

Run these on a booted stock or custom ROM with USB debugging enabled. Save the output with the phone's serial number redacted.

```bash
adb shell getprop ro.product.model
adb shell getprop ro.product.device
adb shell getprop ro.product.name
adb shell getprop ro.board.platform
adb shell getprop ro.boot.hardware
adb shell getprop ro.chipname
adb shell getprop ro.product.cpu.abi
adb shell getprop ro.product.cpu.abilist
adb shell getprop ro.build.version.release
adb shell getprop ro.build.fingerprint
uname -a
cat /proc/cpuinfo
cat /proc/meminfo | head -5
df -h /system /data /cache
ls -l /dev/block/platform/sdio_emmc/by-name/
cat /proc/partitions
```

In a root shell or TWRP terminal, also record the actual partition sizes:

```bash
blockdev --getsize64 /dev/block/platform/sdio_emmc/by-name/SYSTEM
blockdev --getsize64 /dev/block/platform/sdio_emmc/by-name/KERNEL
blockdev --getsize64 /dev/block/platform/sdio_emmc/by-name/RECOVERY
blockdev --getsize64 /dev/block/platform/sdio_emmc/by-name/userdata
```

Acceptance checks before development:

- [ ] Model is `SM-J320FN`; codename is `j3xnlte`.
- [ ] SoC reports Spreadtrum/SC9830/SC8830, **not** Exynos.
- [ ] CPU ABI is 32-bit ARM only.
- [ ] The unit is single-SIM or `/DD`; record which.
- [ ] RAM and storage match the table, or record the difference.
- [ ] `SYSTEM` is 2,048 MiB (or record the real size).
- [ ] Sensor list, NFC presence, and rear/front camera resolution are recorded from the actual unit.
- [ ] Stock firmware version and build number are recorded.
- [ ] TWRP boots, touch works, and a full Nandroid backup plus EFS/modem backup succeeds.

## 6. Sources

- GSMArena, Galaxy J3 (2016) specifications: https://www.gsmarena.com/samsung_galaxy_j3_(2016)-7760.php
- Wikipedia, Galaxy J3 (2016), variant table: https://en.wikipedia.org/wiki/Samsung_Galaxy_J3_(2016)
- postmarketOS wiki, SM-J320FN: https://wiki.postmarketos.org/wiki/Samsung_Galaxy_J3_2016_(samsung-j3xnlte)
- PhoneDB, SM-J320FN/DD: https://phonedb.net/index.php?m=device&id=9825
- Android Headlines on European SM-J320FN staying on Android 5.1.1: https://www.androidheadlines.com/2017/06/samsung-galaxy-j3-2016-gets-may-2017-security-patch.html
- XDA, LineageOS 16.0 for SM-J320F/SM-J320FN (2026-12-21): https://xdaforums.com/t/rom-unofficial-stable-lineageos-16-0-for-the-samsung-galaxy-j3-2016-sm-j320f-sm-j320fn.4813959/
- XDA, TWRP 3.7.0-9.0 for J3 2016: https://xdaforums.com/t/recovery-twrp-3-7-0-9-0-for-samsung-galaxy-j3-2016-sm-j320fn-f-g-m-h-w8-unofficial.4418933
- Pinned source trees are listed in [android9-base.md](android9-base.md).
