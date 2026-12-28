# Compatibility

Research checked: **2026-12-28**.

## 1. Status rule

This table has exactly three statuses: **Working**, **Partially working**, and **Not working**.

- A status is assigned only from a test performed on the actual SM-J320FN with the port build.
- No MIUI 11 port build exists. Therefore **every port row is "Not working" by definition: the function has not been demonstrated.** This is not a claim that the hardware is broken.
- "Reported working" or "Reported not working" in the Base column is a third-party statement about the LineageOS 16 base. It is **not** this project's test and **not** a status for the MIUI port.
- A feature becomes **Working** only after its acceptance test passes more than once and the result is recorded with build ID/date. It becomes **Partially working** only when some sub-functions pass and others fail, with the split documented.

## 2. Device feature table

| Feature | MIUI 11 port status | Base ROM claim (LineageOS 16, third-party, not verified here) | Acceptance test for the port |
| --- | --- | --- | --- |
| Display | **Not working** | Reported working by the ROM author | Screen turns on, correct 720 × 1280 orientation, no tearing, readable text, display sleeps/wakes |
| Touchscreen | **Not working** | Not individually stated | Tap, drag, multitouch, and long-press work in launcher, Settings, and apps for 10 minutes |
| Brightness | **Not working** | Not individually stated | Auto-brightness and manual brightness change panel output; lowest brightness remains usable |
| Audio | **Not working** | Reported working (speaker/headset/earpiece not separated) | Playback through speaker, wired headset, earpiece during call; headphones detection; no clipping or routing lockup |
| Microphone | **Not working** | Not individually stated | Voice recorder, call uplink, and a third-party recording app capture audio |
| Camera | **Not working** | Reported working (photo/video not separated) | Rear and front photo capture, flashlight, autofocus, video recording and playback; test J3 base app and any MIUI camera app separately |
| Wi-Fi | **Not working** | Reported working; author warns of random drops of a few seconds | Associate, stay connected for 30 minutes, transfer data, reconnect after sleep, hotspot |
| Bluetooth | **Not working** | Not individually stated | Scan, pair, transfer file, Bluetooth audio, call audio; reconnect after reboot |
| SIM detection | **Not working** | RIL reported working; SIM detection not separately stated | SIM appears with correct carrier; removal/reinsert detected; airplane mode toggles cleanly |
| Mobile network | **Not working** | RIL reported working; network registration not separately stated | Register on 2G/3G/4G as available; signal strength and network name shown |
| Calls and SMS | **Not working** | Not individually stated | Place/receive call with audio both ways; send/receive SMS; call log updates |
| Mobile data | **Not working** | Not individually stated | Data connection establishes, browser/Play Services traffic works, IPv4/IPv6 as supported, toggles off and on |
| GPS | **Not working** | **Reported not working** by the ROM author | Location fix with GPS-only mode and a GPS test app over 5 minutes; record satellites found |
| Sensors | **Not working** | Not individually stated | Accelerometer, proximity, and any fitted compass respond correctly in a sensor test app; screen rotates if enabled |
| Internal storage | **Not working** | Not individually stated | `/data` mounts, apps install, files read/write after reboot, capacity correct |
| SD card | **Not working** | Not individually stated (older TWRP builds had SD mount issues) | Mount, read/write, eject/reinsert, and use as adopted/portable storage as supported |
| Charging | **Not working** | Not individually stated | Wall charger increases percentage; offline charging animation works; no overheat or reboot |
| Battery reporting | **Not working** | Not individually stated | Percentage and temperature track a charge/discharge cycle; no jumps or stuck values |
| NFC (hardware present only on some units) | **Not working** | **Reported not working on J320FN** by the ROM author | Only if the unit has NFC: enable, scan a tag. If hardware is absent, mark "not applicable" outside the three statuses |
| FM radio | **Not working** | User report: tuner scans, no audio path | Only if required: tune station, audio through headset/speaker, recording. Low priority |

## 3. MIUI experience table

No MIUI port exists, so all rows are **Not working**.

| MIUI feature | Status | Notes for later testing |
| --- | --- | --- |
| MIUI 11 SystemUI | **Not working** | Status bar, navigation, notification shade, Quick Settings/Control Center, lock screen, recents |
| MIUI launcher | **Not working** | Icon grid, folders, widgets, search, recents integration, 16:9 layout |
| MIUI Settings | **Not working** | Opens, shows real J3 status, no missing-hardware crashes, Wi-Fi/Bluetooth/SIM screens work |
| MIUI notification shade and Control Center | **Not working** | Pull-down, toggles, brightness slider, notifications, landscape/portrait |
| MIUI recent apps and lock screen | **Not working** | Recents cards, clear-all, lock screen security, shortcuts, 16:9 layout |
| MIUI Gallery | **Not working** | Reads J3 camera output, plays video, shares, deletes |
| MIUI File Manager | **Not working** | Internal and SD storage, copy/move, USB/SMB features if advertised |
| MIUI Music | **Not working** | Local audio playback through J3 audio paths, headset controls |
| MIUI Calculator | **Not working** | Basic and scientific modes |
| MIUI Clock | **Not working** | Alarms, timer, stopwatch, screensaver, alarm audio |
| MIUI Notes | **Not working** | Create/edit/save notes after reboot; sync must be tested separately |
| MIUI Themes | **Not working** | Likely partial: local theme application first; Mi Account/cloud themes may not work |
| MIUI Security | **Not working** | Permission manager, cleaner, battery, blocklist; test only features that use J3 APIs |
| MIUI icons, fonts, sounds, animations, wallpapers | **Not working** | 320 dpi, 720 × 1280, no missing glyphs, audio volume safe, animations smooth on Mali-400 |
| MIUI 11 boot animation | **Not working** | 720 × 1280, correct timing, no black screen hang |
| MIUI themes support | **Not working** | Signing, theme provider, permissions, offline themes; cloud service dependency unresolved |

## 4. Risk register

| Risk | Severity | Evidence | Mitigation / decision |
| --- | --- | --- | --- |
| Binder protocol mismatch: J3 protocol 7 (32-bit wire fields) vs MIUI `arm_binder64` protocol 8 (64-bit-wide wire fields) | **Critical** | Kernel defconfig and donor ABI research | Implement/test protocol 8 on the 32-bit ARM 3.10.100 kernel and J3 userspace, or use the documented fallback; gate before porting. See [binder-decision.md](binder-decision.md) |
| System image does not fit: donor data ~2,395 MiB vs 2,048 MiB system | **Critical** | Transfer-list measurement | Build a size budget, remove duplicate/optional apps, measure every build; repartition only as a documented last resort |
| Platform signature/shared UID mismatch | **Critical** | MIUI system apps vs test-keys base; standard Android signing model | Prototype with one privileged app; choose a documented strategy and record its security impact |
| Full source manifest is pinned and all URLs/commits verified, but full sync/build is not yet verified | High | All 718 full-manifest and 9 overlay pins reachable (see [manifest-verification-2026-12-28.md](manifest-verification-2026-12-28.md)); only a 7-project subset was checked out; no base build has been run | Sync and build from `manifest/lineage-16.0-j3xnlte-pinned.xml` on a suitable host; record checksum and test results |
| Base reliability unknown to this project | High | Only third-party claims; GPS/NFC reported broken | Build and test base first; treat all base claims as unverified |
| 1.5 GB RAM and Cortex-A7 performance | High | Hardware specification | Measure memory and start-up time; drop optional MIUI services and heavy animations |
| Mali-400 / legacy graphics compatibility | High | Kernel/WIP history; `debug.hwui.renderer=opengl` | Test with base first; keep legacy GL path; avoid newer GPU effects |
| MIUI Camera expectations vs J3 sensors | Medium–High | Donor 13 MP/18:9 vs J3 8 MP/5 MP/16:9 | Test J3 base camera, then MIUI camera; document fallback or failure honestly |
| 18:9 donor resources on a 16:9 screen | Medium | Redmi 6A 720 × 1440 vs J3 720 × 1280 | Overlays for heights, rows, grids, wallpapers, boot animation |
| SELinux denials from MIUI services | Medium | New domains/apps on enforcing base | Narrow policy updates; never ship permissive as final |
| Native library collisions | Medium–High | Both systems ship core and hardware libraries | Generate SONAME/collision report; never overwrite J3 hardware libs |
| Wi-Fi dropouts on the base | Medium | Author-reported base issue | Measure with port; do not hide behind "MIUI bug"; fix or list as known issue |
| Xiaomi account/cloud dependencies | Medium | Themes, security, Gallery sync may need services | Test offline first; do not bypass paid/account checks; mark unsupported features |
| Legal restriction on MIUI redistribution | **Critical for release** | Xiaomi OS User Agreement clauses 2.2, 2.3 | No public ROM with Xiaomi proprietary files without permission; local-only research until then |
| Device assertion broadening | Medium | Base OTA allows `j3xlte`, `j2xlte`, etc. | Port ZIP asserts only `j3xnlte` / SM-J320FN |

## 5. What would move a feature to Working

For each row, record:

1. Date and builders.
2. Base commit, donor build, port build ID, and SHA-256.
3. Exact test steps and number of repetitions.
4. Actual result and log excerpt.
5. Known limitations.

A feature with no recorded test, or tested only on another phone model, stays **Not working**. A feature that works only in one app or one direction (for example speaker but not earpiece) is **Partially working**, with the split stated.
