# Hardware test suite — SM-J320FN (j3xnlte)

Status checked: **2026-12-28**.

> **Nothing in this project has been verified on a phone yet.** No Android 9 base build or MIUI 11 port has been built, flashed, or tested by this project. Every result in this suite is **NOT RUN** until a tester executes it on a physical SM-J320FN and records the evidence. This document prepares the tests; it is not evidence that any test passed.

This suite covers the hardware rows in [compatibility.md](compatibility.md) plus first-boot, stability, memory, and SELinux checks. Use it for the first boot of the LineageOS 16 base and repeat it as a regression suite after every kernel, binder, framework, SELinux, or application change, and for each MIUI 11 test build.

## 1. Evidence levels and hardware baseline

### 1.1 What is verified now

- **Verified on a physical SM-J320FN by this project:** none.
- **Verified by building, booting, or flashing:** none.
- **Third-party statements:** the LineageOS 16 base author and other users report some working and broken functions (see [compatibility.md](compatibility.md)). Those are leads to test, not our results.
- **Documentary or source-tree evidence only:** the items in the second column below. No phone was available to run `getprop`, inspect sensors, or read partitions.

### 1.2 Baseline assumptions to check on the actual unit

| Item | Current evidence | Unit check needed |
| --- | --- | --- |
| Model and codename | Public specs and device tree: SM-J320FN, `j3xnlte` | Read the label under the battery and check `ro.product.model` / `ro.product.device`. Record whether the unit is single-SIM or `/DD`. |
| SoC, CPU, ABI | Source tree and specs: Spreadtrum SC9830I, 4× Cortex-A7, 32-bit ARM only (`armeabi-v7a`) | Record `ro.board.platform`, `ro.product.cpu.abilist`, `ro.product.cpu.abilist64`, `uname -a`. Do not accept an Exynos build. |
| GPU | Source tree and specs: Mali-400 MP, legacy Utgard stack | Record `dumpsys SurfaceFlinger` / graphics logs; visual tests cover it. |
| RAM and storage | Specs/source: 1.5 GB RAM; 8 GB eMMC listed, but some family pages list 16 GB | Record `/proc/meminfo`, `df -h /data`, actual partition sizes. |
| Display | Device tree: 5.0-inch 720 × 1280, 16:9, about 320 dpi | Confirm `wm size`, `wm density`, and physical behavior. |
| Cameras | Specs/source: 8 MP rear (source sensor name `s5k4h5yc_mipi`), 5 MP front (`s5k5e3yx_mipi`), LED flash | Verify both cameras, actual resolutions, autofocus, flash, and video. The fitted module may vary by revision. |
| Battery | Specs: 2,600 mAh, removable | Verify reporting and charging behavior; battery age affects runtime and capacity. |
| Wi-Fi | Source tree: Spreadtrum `sc2341`, 802.11 b/g/n 2.4 GHz, `sprdwl.ko` | Test on a 2.4 GHz access point; 5 GHz is not expected. |
| Bluetooth | Specs: Bluetooth 4.0 or 4.1 depending on the source; Spreadtrum Marlin stack | Test scan, pairing, audio, and reconnect. Record the capabilities seen, not an assumed version. |
| GPS | Hardware is reported present, but the base author reports GPS **not working** on the port | Test GPS-only outdoors for 5 minutes. Do not count network location as GPS. |
| Sensors | Source tree exposes accelerometer and proximity. Compass and gyroscope are **not confirmed**. | List sensors with a trusted test app or `dumpsys sensorservice`; test only fitted sensors. |
| NFC | J3 tree includes NXP PN548/NQ support; some units may have the chip. Base author reports NFC **not working on J320FN**. | Check unit and feature list. If the hardware is absent, record **N/A** outside the three statuses. |
| FM radio | Tuner reported present; base user report says it scans but has no audio | Optional and low priority. Test only if FM is required. |
| Partition layout | Build tree values: 20 MiB boot, 20 MiB recovery, 2,048 MiB system, about 4.91 GiB userdata; **no separate vendor/product/super partition** | Verify with a root shell or TWRP before trusting the values or planning any size change. |
| TWRP / recovery | Unofficial TWRP 3.7.0-9.0 for the `j3xlte` group is reported to support SM-J320FN; not tested here | Confirm TWRP boots, touch works, correct storage mounts, and a backup restores before flashing anything. |

Record the actual values in the test header. If a result differs from the table, record the difference; do not change the table by assumption.

## 2. Preconditions and safety gate

### 2.1 Stop gate — do not flash without this

Before flashing any base, kernel, or MIUI build on the test phone:

- [ ] You own the phone or have permission to modify it. Unlocking may wipe data and trip Knox.
- [ ] You know the exact model and firmware build (`SM-J320FN` or `SM-J320FN/DD`, stock build number).
- [ ] TWRP boots, touch works, and the correct internal storage and partitions are visible.
- [ ] A full Nandroid backup exists for boot, system, data, cache, recovery, EFS/preload (if present in TWRP), stored **outside the phone** on at least two copies.
- [ ] Separate raw backups exist for `efs`, `prodnv`, `PERSDATA`, `l_modem`, `l_ldsp`, `l_gdsp`, `l_fixnv2`, `pm_sys`, and `l_warm` where present. Do not skip modem/NV partitions. A raw backup command is root-level work in TWRP or a root shell; state the method in the log.
- [ ] A stock firmware package for the exact model/build is saved locally for Odin recovery.
- [ ] **A test restore has succeeded**, or you have otherwise proven that the backup can be restored before changing the phone further.
- [ ] You have the base or port build's exact file name, SHA-256, base commit, and build info. Never flash an unknown ZIP. Never flash a donor `boot.img`, `vbmeta`, preloader, bootloader, modem, or firmware image.
- [ ] Battery is at a safe level (at least 30–50% for flashing) and the phone is not hot or damaged. Stop if the battery is swollen, leaking, or unusually hot.
- [ ] A known-good USB data cable and computer are available.

If any backup/recovery box is unchecked, **stop before flashing**. Read-only checks on the current working ROM are allowed, but do not claim a base or port test.

### 2.2 Test equipment and access

Prepare:

- Physical SM-J320FN test unit, charged and stable.
- Host computer with working `adb` (Android Platform Tools) and a USB data cable. For host commands below, use a bash-like shell on Linux, macOS, or WSL2. On Windows outside WSL2, run the equivalent commands in WSL2 or use the phone UI and save the output manually.
- Test SIM with an active number, SMS allowance, and mobile data if available.
- A second phone and a consenting person/number for calls and SMS. Do not call emergency numbers.
- A known 2.4 GHz Wi-Fi access point and, for hotspot, a second Wi-Fi client.
- Wired headset, a Bluetooth audio device (and preferably a second Bluetooth phone/computer for transfer), and a dedicated microSD card (it may be erased).
- Known-good 5 V wall charger and cable.
- Optional trusted test apps: a sensor tester, GPS test app with satellite display, an NFC reader, and one known-good test APK. Install apps only from sources you trust, and record package names and versions. Do not use root unless a step explicitly says TWRP/root and you understand it.

### 2.3 ADB setup and test log folder

On the phone, enable **Developer options → USB debugging**, connect to the host, and accept the RSA prompt. Keep the screen unlocked when a command or UI step needs it.

```bash
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
LOG="$HOME/j3xnlte-test-logs/$STAMP"
mkdir -p "$LOG"
adb devices | tee "$LOG/adb-devices.txt"
```

Expect the phone state to be `device`. `unauthorized` means accept the prompt; `offline` means replug the cable, revoke USB debugging authorizations, or restart the ADB server (`adb kill-server && adb start-server`). If ADB still fails, record the exact error and use UI/test-app steps where possible. Keep logs outside Git. Before sharing logs, redact serial numbers, IMEI, phone numbers, SSIDs, MAC addresses, and account names.

### 2.4 Run order and repetition rule

1. If the phone still runs stock Android 5.1.1, record a read-only stock baseline: hardware presence, NFC, sensors, camera resolutions, storage size, partition sizes, and backup. Do not unlock or flash yet unless the safety gate is complete.
2. Flash the base build only after the safety gate passes. Record first-boot time and complete **X-01** plus the smoke tests in **H-01–H-20**.
3. Repeat the full suite after the binder/kernel change and after each MIUI integration milestone.
4. Record each run with its own build ID and date. A feature can move to **Working** in [compatibility.md](compatibility.md) only after its acceptance checks pass in **more than one run** (at least two separate runs, with one after a reboot) and the evidence is saved. A partial split must be stated. A hardware-absent result is **N/A**, outside the three compatibility statuses.

## 3. Common commands

Run these from the host before testing each build. They write evidence into `$LOG` (created in section 2.3).

```bash
# Device identity without serial/IMEI.
{
  for p in ro.product.model ro.product.device ro.product.name \
           ro.build.display.id ro.build.fingerprint \
           ro.build.version.release ro.build.version.sdk \
           ro.product.cpu.abi ro.product.cpu.abilist ro.product.cpu.abilist64 \
           ro.board.platform ro.boot.hardware ro.bootloader ro.crypto.state; do
    printf '%s=' "$p"
    adb shell getprop "$p"
  done
} | tee "$LOG/device-identity.txt"

adb shell uname -a | tee "$LOG/uname.txt"
adb shell cat /proc/meminfo | head -n 10 | tee "$LOG/meminfo.txt"
adb shell df -h /system /data /cache | tee "$LOG/df.txt"
adb shell dumpsys battery | tee "$LOG/battery-start.txt"
adb logcat -b all -d -v threadtime > "$LOG/logcat-baseline.txt" 2>&1
```

If a command is missing or returns a permission error, record the exact message. Do not root the ROM to make a test pass. Screenshots can be saved with `adb exec-out screencap -p > "$LOG/<test>-screenshot.png"`; a screenshot records UI state, not physical panel defects or audio.

Useful full diagnostic snapshot when a test fails:

```bash
adb logcat -b all -d -v threadtime > "$LOG/logcat-failure.txt" 2>&1
adb shell dumpsys activity processes > "$LOG/processes-failure.txt" 2>&1
```

## 4. Hardware tests

For every test, record: test ID, build ID, date/time UTC, repetitions, exact steps, observed result, evidence files, and limitations. Use the result rules in section 5.

### H-01 — Display

**Commands (host):**

```bash
adb shell wm size | tee "$LOG/H-01-wm-size.txt"
adb shell wm density | tee "$LOG/H-01-wm-density.txt"
adb shell dumpsys display | grep -E -m 8 'mBaseDisplayInfo|DisplayDeviceInfo|real [0-9]+x[0-9]+' | tee "$LOG/H-01-display.txt"
adb shell dumpsys power | grep -E 'mWakefulness|Display Power' | tee "$LOG/H-01-power.txt"
adb exec-out screencap -p > "$LOG/H-01-home.png"
```

**Steps:**

1. Boot to the home screen. Check orientation, scale, text clarity, colors, and layout at 320 dpi; look for black bands, wrong rotation, or stretched UI.
2. Open an app and Settings, scroll, and open a photo or video. Look for persistent tearing, flicker, or graphics corruption.
3. Press Power to sleep, wait, wake, and unlock. Repeat at least three times. Let the screen time out by itself once.
4. Save the screenshot as UI evidence. Screenshots do not prove panel or touch behavior.

**Pass:** screen turns on, reports 720 × 1280 and 320 dpi (or record the exact values), orientation and text are readable, sleep/wake works repeatedly, and no persistent tearing or graphics corruption appears. Record any dead pixels or physical damage separately; compare with the stock state if the unit is used.

**Partial:** display works but one subcheck fails, such as wrong density/scale, sleep/wake problem, or intermittent tearing, with the split stated.

**Fail:** no display, black screen, boot animation hang, wrong resolution/orientation that makes the UI unusable, persistent severe corruption, or sleep/wake failure.

**Unknown / blocked:** you cannot observe the panel or capture a screenshot. A screenshot alone cannot prove the absence of physical panel defects.

### H-02 — Touchscreen

**Commands (host):**

```bash
adb shell dumpsys input | grep -i -A 12 -E 'Touch|TouchScreen|Goodix|FocalTech|sec_touch' | head -n 120 | tee "$LOG/H-02-input.txt" 2>&1
adb shell getevent -pl 2>&1 | head -n 120 | tee "$LOG/H-02-getevent.txt"
```

`getevent` may print a permission error; record it and continue with manual tests. `adb shell input tap 360 640` or `input swipe ...` injects synthetic events and does **not** test the digitizer; use it only as a UI sanity check, not as touchscreen evidence.

**Steps:**

1. In launcher, Settings, and at least one other app, tap icons, buttons, and text fields; drag a list; long-press an icon; pinch-zoom where supported.
2. Test all four screen edges and corners, plus the center.
3. Use touch continuously for 10 minutes while switching apps and using the keyboard.
4. If the unit has physical navigation keys (Home/Back/Recents), test them separately and record any issue outside the touchscreen row.

**Pass:** tap, drag, multitouch/pinch, and long-press work in the launcher, Settings, and apps for 10 minutes; no dead zones, ghost touches, or stuck contacts.

**Partial:** some gestures, regions, or apps work while others fail or become unstable; state exactly which.

**Fail:** touch does not work, is offset, registers false touches, sticks, or becomes unusable during the 10-minute test.

**Unknown / blocked:** no working touch or cannot observe the physical gestures. Synthetic `input` events do not count as a pass.

### H-03 — Brightness

**Commands (host):**

```bash
adb shell settings get system screen_brightness | tee "$LOG/H-03-brightness.txt"
adb shell settings get system screen_brightness_mode | tee -a "$LOG/H-03-brightness.txt"
adb shell dumpsys power | grep -i brightness | tee -a "$LOG/H-03-brightness.txt"
```

**Steps:**

1. Open **Settings → Display → Brightness level**. Move the manual slider from minimum to maximum and back. Check the panel changes and that the lowest level is still usable.
2. Toggle adaptive/auto brightness. Cover the light sensor near the earpiece with a hand or dark cloth, then shine a light on it. Check whether brightness changes.
3. Check that the brightness slider in Quick Settings agrees with the Settings slider. Leave adaptive brightness in the state you want to record.
4. LiveDisplay is a separate feature reported broken on the base. Do not use a LiveDisplay result as the result for basic brightness; record it separately as a known issue.

**Pass:** manual brightness changes panel output, auto-brightness responds to light and dark, and the lowest brightness is usable.

**Partial:** one of manual or auto brightness works, or brightness changes but the lowest setting is unreadable or unstable; state the split.

**Fail:** brightness cannot be changed, screen stays black at normal settings, or the control crashes/locks the UI.

**Unknown / blocked:** the light sensor or visual judgment cannot be checked (for example, remote testing without a light source).

### H-04 — Audio

**Commands (host):**

```bash
adb shell dumpsys audio > "$LOG/H-04-audio.txt" 2>&1
adb shell dumpsys media.audio_flinger > "$LOG/H-04-audioflinger.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'AudioFlinger|AudioPolicy|audio|Speaker|Earpiece|Headset|Wired' > "$LOG/H-04-logcat.txt" 2>&1
```

Prepare a known local audio file (music or speech) in `/sdcard/Download/`, for example `adb push <local-audio-file> /sdcard/Download/j3-audio-test.mp3`.

**Steps:**

1. Play the file through the loudspeaker. Listen for clear audio, clipping, crackle, or silence. Press Volume Up and Volume Down and watch the volume UI.
2. Plug in a wired headset. Confirm the audio route switches to the headset, check headset volume, and test headset buttons/microphone if the headset has them.
3. Unplug the headset. Confirm audio returns to the speaker without a routing lockup.
4. During a cellular call (see **H-11**), check the earpiece, speakerphone, and wired headset earpiece/microphone. If calling is blocked, record the earpiece route as not tested.
5. Repeat a route switch at least three times. Capture `dumpsys audio` before and after.

**Pass:** speaker playback is clear, wired headset is detected and plays audio, earpiece playback works during a call, and switching routes does not clip or lock up.

**Partial:** some routes work and others fail or are untested because equipment is missing; state exactly which routes passed. Do not claim full audio pass if a required route was not tested.

**Fail:** no audio from the speaker, severe distortion, headset detection/route failure that cannot recover, or a routing lockup.

**Unknown / blocked:** no headset, no local audio file, or no way to make a call for the earpiece check. Mark the affected subchecks blocked.

### H-05 — Microphone

**Commands (host):**

```bash
adb shell dumpsys audio > "$LOG/H-05-audio.txt" 2>&1
adb shell ls -lt /sdcard/Download /sdcard/Recordings 2>&1 | head -n 30 | tee "$LOG/H-05-recordings.txt"
adb logcat -b all -d -v threadtime | grep -i -E 'AudioRecord|AudioFlinger|MIC|RecordThread|recorder' > "$LOG/H-05-logcat.txt" 2>&1
```

**Steps:**

1. Record your voice for 10–15 seconds with the built-in recorder app (or another trusted recorder if the ROM has none). Play it back and check that it is intelligible, not silent, and not badly clipped.
2. Make a call to a consenting second phone (see **H-11**). Ask whether your voice is clear on the uplink. Test with the earpiece/phone mic and with speakerphone; test a wired headset microphone if available.
3. If a third-party recording app is part of the acceptance target, record a short clip with it and play it back. Follow local law and get consent before recording a call; do not record another person without permission.
4. Save the recording file path and time. Pull the file to the host if useful (`adb pull <phone-path> "$LOG/"`).

**Pass:** the built-in recorder captures intelligible audio, call uplink audio is clear in both directions of the test, and the third-party recording app captures audio when that subcheck is in scope.

**Partial:** some capture paths work and others fail; state whether recorder, call uplink, and third-party app each passed.

**Fail:** the recorder or call uplink captures silence, severe noise, or clipping.

**Unknown / blocked:** no second phone for the call uplink test, no third-party app available, or no consent for call recording. Mark the specific subcheck blocked.

### H-06 — Camera

**Commands (host):**

```bash
adb shell pm list features | grep -i camera > "$LOG/H-06-camera-features.txt" 2>&1
adb shell dumpsys media.camera > "$LOG/H-06-camera-service.txt" 2>&1
adb shell ls -lt /sdcard/DCIM/Camera 2>&1 | head -n 20 | tee "$LOG/H-06-files.txt"
adb logcat -b all -d -v threadtime | grep -i -E 'Camera|CameraService|s5k4h5yc|s5k5e3yx|CAM_' > "$LOG/H-06-logcat.txt" 2>&1
```

**Steps:**

1. Open the camera app provided by the build (J3 base camera app on the base build; separate MIUI camera test when a MIUI build exists). Grant camera/storage permissions if prompted.
2. Rear camera: check the preview, tap to focus and test autofocus on near and far objects, take at least three photos, test flash off/auto/on (and the torch toggle if present), and record a 10-second video. Play the photos and video back.
3. Front camera: take at least two photos and record a short video if the app supports it. Play them back.
4. Check saved files with `ls` and pull one still and one video to the host if useful. Record the actual image dimensions from the gallery/file details or host `file`/EXIF tools.
5. Repeat the steps in the MIUI camera app only after a MIUI build is installed. Record base and MIUI camera results separately.

**Pass:** rear and front photo capture work, rear autofocus and flash work, and rear/front video recording and playback work as supported. Record actual resolutions; do not assume 8 MP/5 MP without checking.

**Partial:** some functions work and others fail, for example photos work but video fails, or rear works and front fails; state the split.

**Fail:** camera app crashes, preview is black/garbled, or photos/video cannot be captured at all.

**Unknown / blocked:** permission/app cannot be opened, or required hardware observation is impossible. Do not count the camera preview from another device as a pass.

### H-07 — Wi-Fi

**Commands (host):**

```bash
adb shell pm list features | grep -i wifi | tee "$LOG/H-07-features.txt"
adb shell dumpsys wifi > "$LOG/H-07-wifi-start.txt" 2>&1
adb shell dumpsys connectivity > "$LOG/H-07-connectivity.txt" 2>&1
adb shell ping -c 4 1.1.1.1 | tee "$LOG/H-07-ping-ip.txt" 2>&1
adb shell ping -c 4 example.com | tee "$LOG/H-07-ping-dns.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'Wifi|wlan|sprdwl|supplicant|ConnectivityService' > "$LOG/H-07-logcat.txt" 2>&1
```

Use a **2.4 GHz** access point; the hardware is specified as 2.4 GHz only. Redact the SSID/MAC before sharing logs.

**Steps:**

1. Connect to the test AP from Settings/Quick Settings. Open a web page and transfer a file of at least 10 MB (or run the pings above for a lighter check).
2. Start a 30-minute soak: keep the phone connected and run a continuous ping on the host in one terminal, for example `adb shell ping -i 1 1.1.1.1 | tee "$LOG/H-07-ping-30min.txt"`; stop with Ctrl+C after 30 minutes. Count timeouts and long gaps. If the command is unavailable, record the start/end time and use `dumpsys wifi` snapshots plus manual browsing.
3. Put the phone to sleep for 1 minute, wake it, unlock, and confirm Wi-Fi reconnects and passes traffic without manual repair.
4. Toggle Wi-Fi off and on. Disconnect/reconnect the AP. Test **Settings → Network & Internet → Hotspot & tethering** (Wi-Fi hotspot) with a second client if available; capture `dumpsys wifi` while the hotspot is active.
5. Save `dumpsys wifi` at the end and search the log for disconnect reasons.

**Pass:** associates with the test AP, transfers data, stays usable for 30 minutes with no interruption longer than 5 seconds that needs manual recovery, reconnects after sleep, and hotspot works when that subcheck is tested.

**Partial:** connects and transfers data but shows the reported short random drops, fails to reconnect after sleep, or fails one subcheck such as hotspot; record every drop duration and the exact split.

**Fail:** cannot see, associate with, or pass traffic over the test AP, or Wi-Fi crashes the system.

**Unknown / blocked:** no test AP or no 30-minute window. A missing second client blocks only the hotspot subcheck.

### H-08 — Bluetooth

**Commands (host):**

```bash
adb shell pm list features | grep -i bluetooth > "$LOG/H-08-features.txt" 2>&1
adb shell dumpsys bluetooth_manager > "$LOG/H-08-bt-start.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'Bluetooth|BluetoothAdapter|bt_|A2DP|HFP|AVDTP' > "$LOG/H-08-logcat.txt" 2>&1
```

**Steps:**

1. Toggle Bluetooth on in Quick Settings or Settings. Scan for nearby devices; save a screenshot or dump.
2. Pair with a Bluetooth audio device. Play music over A2DP. Check track controls and volume if supported.
3. Pair with a second phone/computer for file transfer. Send a small test file both ways if the build exposes Bluetooth sharing; if the share option is missing, record that as a subcheck result, not an assumption.
4. If calls work (see **H-11**), pair a Bluetooth headset with microphone and test call audio through HFP, including the headset microphone.
5. Reboot the phone and check whether the paired device reconnects. Toggle Bluetooth off/on once more.
6. Record the exact features/devices seen; do not claim a specific Bluetooth version unless the stock UI or a trusted app proves it.

**Pass:** scans and pairs, plays Bluetooth audio, transfers a file when Bluetooth sharing is part of the build, routes call audio when a call-capable headset is tested, and reconnects after reboot.

**Partial:** some subchecks pass and others fail (for example audio works but file transfer is unavailable/fails, or call audio fails); state the split.

**Fail:** Bluetooth cannot be enabled, cannot scan, crashes, or a core paired-audio function fails.

**Unknown / blocked:** no Bluetooth accessory/second device or no working call path for the call-audio subcheck. Mark only the affected subcheck blocked.

### H-09 — SIM detection

**Commands (host):**

```bash
adb shell getprop gsm.sim.state | tee "$LOG/H-09-sim-state.txt"
adb shell getprop gsm.operator.alpha | tee -a "$LOG/H-09-sim-state.txt"
adb shell getprop gsm.sim.operator.alpha | tee -a "$LOG/H-09-sim-state.txt"
adb shell dumpsys telephony.registry | grep -i -E 'mSimState|mServiceState|mSignalStrength|mOperator|mPhoneCount|mCallState' > "$LOG/H-09-telephony.txt" 2>&1
adb shell service list | grep -i -E 'phone|isms|telephony|ril' > "$LOG/H-09-services.txt" 2>&1
```

**Steps:**

1. Insert an active test SIM (record single-SIM or `/DD`), boot, and open **Settings → About phone → SIM status/IMEI** (do not record IMEI in shared logs) or **Network & Internet → Mobile network**. Confirm the SIM is detected and the carrier name is correct.
2. Toggle airplane mode on, wait, and turn it off. Confirm radio state returns and the SIM is still detected.
3. Power off, remove the back cover/battery, remove and reinsert the SIM, then boot. Confirm detection.
4. On a `/DD` unit, test both SIM slots and the default SIM selection if available. On a single-SIM unit, record that second-slot testing is not applicable.

**Pass:** SIM appears with the correct carrier, removal/reinsert is detected after boot, and airplane mode toggles cleanly.

**Partial:** SIM is detected but removal/reinsert or airplane mode fails, or only one slot works on a `/DD` unit; state the split.

**Fail:** SIM is not detected or the telephony service crashes.

**Unknown / blocked:** no active test SIM or no ability to remove/reinsert it. Do not mark a SIM pass by enabling Wi-Fi calling or a VoIP app.

### H-10 — Mobile network

**Commands (host):**

```bash
adb shell dumpsys telephony.registry | grep -i -E 'mServiceState|mSignalStrength|mNetworkType|mOperator|mDataRegState|mVoiceRegState' > "$LOG/H-10-network.txt" 2>&1
adb shell getprop gsm.network.type | tee "$LOG/H-10-network-props.txt"
adb shell getprop gsm.operator.alpha | tee -a "$LOG/H-10-network-props.txt"
```

**Steps:**

1. With mobile data off if desired, open **Settings → Network & Internet → Mobile network** and confirm registration, carrier/network name, and signal strength.
2. Open preferred network type and switch among the types the carrier and test SIM support (for example LTE/3G/2G). Record which types register and whether signal/network name update.
3. Toggle airplane mode off/on and confirm re-registration.
4. Record the available bands/network modes only if shown by the UI or a trusted app. Do not assume a carrier feature such as VoLTE.

**Pass:** the phone registers on the available network types, shows the correct network name and usable signal, and re-registers after airplane mode.

**Partial:** registers only on some modes or shows wrong strength/name, or one mode fails; state which modes were tested and what the carrier supports.

**Fail:** no network registration with a known-good SIM and coverage.

**Unknown / blocked:** no SIM, no carrier coverage, or the carrier requires a network mode this unit cannot use.

### H-11 — Calls and SMS

Use only your own test numbers and obtain consent from the person on the second phone. Do not call emergency numbers. Record a two-way audio check; the second phone has the other audio path.

**Commands (host):**

```bash
adb shell dumpsys telecom > "$LOG/H-11-telecom.txt" 2>&1
adb shell dumpsys telephony.registry > "$LOG/H-11-telephony.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'Telecom|Telephony|RIL|Ims|SMS|SmsManager|Call' > "$LOG/H-11-logcat.txt" 2>&1
```

**Steps:**

1. Confirm a SIM is detected and the phone has signal (**H-09**, **H-10**). Power on the second phone with a reachable number.
2. From the Dialer, place a call to the second phone. Answer it. Check ringing, earpiece audio in both directions, hangup, and the call-log entry on both phones. Repeat at least twice.
3. Call the test phone from the second phone. Answer, check two-way audio and the call log, then hang up.
4. During one call, test speakerphone and a wired or Bluetooth headset if available; check microphone uplink as in **H-05**.
5. Send an SMS from the test phone to the second phone. Send a reply back. Check timestamps and that both messages appear in the messaging app. Repeat once.
6. Record whether VoLTE/IMS is present or required by the carrier; do not claim VoLTE unless tested. If calls fail on LTE-only and 2G/3G is available, record that limitation and test the available fallback mode.

**Pass:** place and receive calls with two-way audio, clean hangup and call-log updates, and send/receive SMS in both directions.

**Partial:** some subchecks pass and others fail, for example calls work but SMS fails, or calls work with one-way audio; state the exact split.

**Fail:** cannot place or receive a call, no two-way audio, SMS fails, or the telephony process crashes/reboots the phone.

**Unknown / blocked:** no active SIM/allowance, no second phone/consenting person, or the carrier requires a service (such as VoLTE) the test setup cannot provide.

### H-12 — Mobile data

**Commands (host):**

```bash
adb shell settings get global mobile_data | tee "$LOG/H-12-data-setting.txt"
adb shell dumpsys connectivity > "$LOG/H-12-connectivity.txt" 2>&1
adb shell dumpsys telephony.registry | grep -i -E 'mDataConnectionState|mDataActivity|mServiceState|mSignalStrength' > "$LOG/H-12-telephony.txt" 2>&1
adb shell ping -c 4 1.1.1.1 | tee "$LOG/H-12-ping-ip.txt" 2>&1
adb shell ping -c 4 example.com | tee "$LOG/H-12-ping-dns.txt" 2>&1
```

**Steps:**

1. Turn Wi-Fi off. Enable mobile data in Quick Settings/Settings. Confirm the mobile data icon appears and the SIM has an active data plan/APN.
2. Open a browser and load `https://example.com` (or another known HTTPS site). Use a browser/HTTP check instead of Play Services if GApps are absent.
3. Toggle mobile data off and on, and toggle airplane mode off/on. Confirm data returns.
4. Inspect the `dumpsys connectivity` snapshot for the mobile link's IPv4/IPv6 addresses and record which stack the carrier provided. Do not claim both stacks if only one is present.
5. If data fails, record the APN and network state and try the carrier's documented APN setting only if you understand it.

**Pass:** mobile data attaches, browser/HTTP traffic works, toggles off and on cleanly, and the working address family (IPv4 and/or IPv6) is recorded.

**Partial:** data connects but a subcheck fails (for example no DNS, no IPv6 when provided, or toggle requires manual repair); state the split.

**Fail:** no mobile data connection with a known-good data SIM and coverage, or traffic never passes.

**Unknown / blocked:** no data allowance/SIM, no coverage, or APN settings unavailable. Do not use Wi-Fi traffic as a mobile data pass.

### H-13 — GPS

The base author reports GPS **not working**. Test it independently; do not copy that report as this project's result.

**Commands (host):**

```bash
adb shell settings get secure location_mode | tee "$LOG/H-13-location-mode.txt"
adb shell dumpsys location > "$LOG/H-13-location.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'Gnss|GPS|Location|gpsd|loc_hal' > "$LOG/H-13-logcat.txt" 2>&1
```

**Steps:**

1. Go outdoors with a clear view of the sky. Open **Settings → Location**, turn location on, and choose **Device only / GPS only** (turn off Wi-Fi/Bluetooth scanning if the menu offers it).
2. Start a trusted GPS test app that shows satellites in view/used, fix status, and accuracy. Clear assistance data only if the app offers a safe non-destructive option; record what you did.
3. Start a stopwatch and wait at least **5 minutes** for a GPS-only fix. Record time to first fix, satellites in view/used, accuracy, and a screenshot. Save `dumpsys location` during/after.
4. Do not count a network/Wi-Fi/cell location fix as a GPS pass. Record whether network location works separately.
5. If no fix occurs, record the exact log lines and whether the GPS provider is present/enabled.

**Pass:** GPS-only obtains a location fix outdoors within 5 minutes with GPS satellites used, and accuracy is recorded.

**Partial:** GPS fixes but takes longer than 5 minutes or has poor repeatability/accuracy; state the measurements. Network-only location does not count as a GPS pass.

**Fail:** no GPS-only fix within 5 minutes outdoors, or the location/GNSS service crashes.

**Unknown / blocked:** indoor testing, no clear sky, no satellite test app, or `dumpsys`/logs unavailable. Retest outdoors before assigning a final result if possible.

### H-14 — Sensors

**Commands (host):**

```bash
adb shell pm list features | grep -i sensor > "$LOG/H-14-features.txt" 2>&1
adb shell dumpsys sensorservice > "$LOG/H-14-sensorservice.txt" 2>&1
```

**Steps:**

1. Open a trusted sensor test app. Record every sensor it lists with vendor/name/type, especially accelerometer, proximity, magnetometer/compass, and gyroscope. Compare the list with the `dumpsys sensorservice` snapshot.
2. Accelerometer: tilt and rotate the phone; confirm the axes and values respond. Enable auto-rotate and turn the phone between portrait and landscape in an app that supports rotation.
3. Proximity: cover and uncover the area near the earpiece in the sensor app. During a call, confirm the screen turns off when the phone is held to the ear and returns when moved away (if calling is available).
4. Compass/magnetometer and gyroscope: test only if the sensor is listed/fitted. Compare the compass with a known direction and check for smooth, plausible values.
5. Record the fitted sensor list, not just the source-tree list. If an unconfirmed sensor is absent, do not claim it as a failure; mark it not fitted/N/A with the evidence.

**Pass:** accelerometer and proximity respond correctly, auto-rotate works when enabled and supported by the app, and any fitted compass works.

**Partial:** some fitted sensors work and others fail (for example accelerometer works but proximity fails); state each sensor.

**Fail:** accelerometer or proximity is unusable, or a fitted sensor causes crashes/unrecoverable hangs.

**Unknown / blocked:** no trusted sensor app/test observation, or unconfirmed presence cannot be determined.

### H-15 — Internal storage

**Commands (host):**

Create a test file on the host first:

```bash
head -c 1048576 /dev/urandom > "$LOG/j3-storage-test-local.bin"
HOST_HASH="$(sha256sum "$LOG/j3-storage-test-local.bin" | awk '{print $1}')"
echo "$HOST_HASH" | tee "$LOG/H-15-local-hash.txt"

adb shell df -h /data /system /cache | tee "$LOG/H-15-df.txt"
adb shell mount | grep -E ' /data | /system | /cache ' | tee "$LOG/H-15-mount.txt" 2>&1
adb shell getprop ro.crypto.state | tee "$LOG/H-15-crypto.txt"
adb push "$LOG/j3-storage-test-local.bin" /sdcard/Download/j3-storage-test.bin
adb shell ls -l /sdcard/Download/j3-storage-test.bin | tee "$LOG/H-15-file-before.txt"
```

If `sha256sum` is missing on the host, use `shasum -a 256` instead.

**Steps:**

1. Record free space and mounts. Compare `/data` capacity and **Settings → Storage** with the unit's actual eMMC size; do not assume 8 GB or 16 GB before checking.
2. Copy the 1 MiB test file to `/sdcard/Download/`. Reboot the phone, wait for boot (**X-01** commands), and check the file still exists. Pull it back and compare hashes:
   ```bash
   adb pull /sdcard/Download/j3-storage-test.bin "$LOG/j3-storage-test-pulled.bin"
   sha256sum "$LOG/j3-storage-test-local.bin" "$LOG/j3-storage-test-pulled.bin" | tee "$LOG/H-15-hash-compare.txt"
   ```
3. Install and open one trusted test APK (`adb install -r <trusted-test.apk>`, or copy it to the phone and install through the UI). Record the package name and whether it launches after a reboot.
4. Delete the test file from the phone through the Files app or `adb shell rm /sdcard/Download/j3-storage-test.bin` (only your own test file). Check that storage space is released.
5. Check that data remains intact after reboot. Record any error dialogs, unmounted volumes, or wrong capacity.

**Pass:** `/data`, `/system`, and `/cache` mount; the 1 MiB file persists with a matching SHA-256 after reboot; a trusted app installs and runs; capacity matches the actual unit within normal filesystem overhead.

**Partial:** storage mounts and persists but app install fails, capacity is reported incorrectly, or another subcheck fails; state the split.

**Fail:** data/system does not mount, the test file is lost or corrupted after reboot, or apps cannot be installed due to storage errors.

**Unknown / blocked:** no trusted test APK or no working reboot path. Do not treat a RAM-only `/sdcard` artifact as proof without the reboot check.

### H-16 — SD card

Use a **dedicated test microSD card**; checking and adopting storage can erase it. Back up anything on the card first. Insert the card only when the phone is powered off if you follow normal J3 hardware care.

**Commands (host):**

```bash
adb shell sm list-volumes all | tee "$LOG/H-16-volumes.txt" 2>&1
adb shell sm list-disks | tee -a "$LOG/H-16-volumes.txt" 2>&1
adb shell dumpsys diskstats > "$LOG/H-16-diskstats.txt" 2>&1
adb shell ls -l /storage | tee "$LOG/H-16-storage-dirs.txt"
```

**Steps:**

1. With the phone booted and the test card inserted, check **Settings → Storage** and a file manager for the SD card volume. Record the volume name and capacity.
2. Read a file from the card, then copy/write a test file to the card and copy it back. If a readable volume path is listed under `/storage`, check it with `ls -l /storage/<vol>/...`.
3. Power off, remove and reinsert the card, boot, and confirm it mounts and the test file persists.
4. Portable storage is the default check. If you test **adopted storage**, use only a blank dedicated test card: **Settings → Storage → SD card → Format as internal**. Record that the card was wiped. Test moving/migrating data or installing a small app if the build supports it, then decide whether to revert to portable. Do not use a card with data you need.
5. Record any mount errors, read-only state, or remount loops.

**Pass:** the card mounts, reads and writes files, survives eject/reinsert, and works as adopted storage if adopted storage is tested.

**Partial:** some subchecks pass and others fail, for example portable read/write works but adopted storage fails or the card is read-only; state the split.

**Fail:** the card is not detected, cannot be read/written, or causes data loss, kernel errors, or a boot hang.

**Unknown / blocked:** no dedicated microSD card. If the build has no adopted-storage option, record that as a limitation; do not claim adopted storage passed.

### H-17 — Charging

Use a known-good 5 V wall charger and cable, not a PC USB port for the wall-charger check. Start above roughly 20% and below roughly 80% so a level change is visible. **Stop immediately** if the battery is swollen, leaking, smells strange, or becomes dangerously hot.

**Commands (host):**

```bash
adb shell dumpsys battery | tee "$LOG/H-17-battery-before.txt"
# Connect the wall charger; wait 2 minutes.
adb shell dumpsys battery | tee "$LOG/H-17-battery-plugged.txt"
adb shell dumpsys power | grep -i -E 'mWakefulness|mPlugType|mCharging|mBatteryLevel' > "$LOG/H-17-power.txt" 2>&1
```

**Steps:**

1. Record level, status, AC/USB powered flag, voltage, and temperature before plugging in.
2. Plug in the wall charger. Confirm the charging indicator in the status bar/lock screen. Wait 15–30 minutes and take another `dumpsys battery` sample. Confirm the percentage rises and the temperature stays plausible.
3. Unplug and replug once. Check that charging starts again.
4. Power the phone off completely. Plug the wall charger and watch for the offline charging screen/animation. Leave it for 5 minutes, unplug, and boot. Record whether offline charging worked and whether the battery level rose.
5. Note any reboot, charging stall, unusual heat, or screen not waking.

**Pass:** the battery level rises while connected to the wall charger, offline charging screen/animation works and charges, and there is no reboot or dangerous overheating.

**Partial:** online charging works but offline charging fails, or another subcheck fails; state the split and temperature/level observations.

**Fail:** no charging, repeated reboots, or overheating/hazardous battery behavior (disconnect and stop testing).

**Unknown / blocked:** no known-good charger/cable, battery is not in a safe state, or the unit cannot be powered off/on safely.

### H-18 — Battery reporting

**Commands (host):**

```bash
adb shell dumpsys battery | tee "$LOG/H-18-battery-<timestamp>.txt"
adb shell dumpsys batterystats | head -n 80 > "$LOG/H-18-batterystats.txt" 2>&1
adb shell cat /sys/class/power_supply/battery/capacity 2>&1 | tee "$LOG/H-18-sysfs-capacity.txt"
```

The sysfs read may fail without root; record the error and rely on `dumpsys battery` and the UI. In `dumpsys battery`, `temperature` is usually in tenths of a degree Celsius (for example 300 means 30.0 °C). Record exact raw values.

**Steps:**

1. Discharge phase: keep the screen on or use the phone normally for 30 minutes. Every 2 minutes (or at least 5 samples) record `dumpsys battery` output: level, scale, status, AC/USB powered, voltage, temperature, and health.
2. Compare the status-bar/Settings percentage with `dumpsys battery` at the start and end.
3. Charge phase: connect the wall charger and sample at least 5 times over 15–30 minutes during charging. Record the same fields.
4. Look for stuck percentage, impossible jumps (for example 40% to 5% with no use), a temperature that does not track charging/use, or health/status errors. Do not discharge below about 10%; stop if the battery overheats.
5. Record battery age/condition if known. An old 2,600 mAh battery may have reduced runtime; that alone is not a reporting failure.

**Pass:** percentage and temperature change plausibly across discharge and charge, UI and `dumpsys` agree, no stuck values over the active windows, and no impossible jumps.

**Partial:** level works but temperature is stuck/invalid, or one phase fails; state the split.

**Fail:** percentage or temperature is stuck or absurd across the cycle, or the phone shuts down unexpectedly due to bad reporting.

**Unknown / blocked:** cannot observe a 30-minute window, battery is damaged/unsafe, or the unit cannot boot.

### H-19 — NFC (if present)

Some J3 units may have an NXP PN548/NQ chip; some may not. The base author reports NFC **not working on J320FN**. Do not assume the chip is present or absent without checking the unit.

**Commands (host):**

```bash
adb shell pm list features | grep -i nfc > "$LOG/H-19-features.txt" 2>&1
adb shell getprop | grep -i nfc > "$LOG/H-19-props.txt" 2>&1
adb shell dumpsys nfc > "$LOG/H-19-nfc.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'Nfc|NfcService|Nxp|PN548' > "$LOG/H-19-logcat.txt" 2>&1
```

**Steps:**

1. Determine presence: check the unit label/history, the feature list, `dumpsys nfc`, TWRP/hardware inspection if needed, and a trusted NFC reader app's hardware status. Record the evidence. If the hardware is absent, record **N/A** outside the three compatibility statuses.
2. If present: open Settings and look for NFC (for example **Connected devices → NFC** or the build's equivalent). Try to enable it.
3. With a known NDEF tag, use a trusted NFC reader app or the system's tag reader. Hold the tag at the NFC antenna area on the back and record whether the tag is detected/read.
4. Do not test payments, bank cards, or Xiaomi/Google pay features; they need unavailable services and are out of scope. Record any NFC service crash or logcat error.

**Pass:** NFC enables and reliably reads a known NDEF tag.

**Partial:** NFC service runs/toggles but tag reads are unreliable or fail; state the exact behavior. (The base author's "not working" report would map to fail/partial only after this project tests it.)

**Fail:** NFC hardware is present but cannot be enabled, the service crashes, or reads never work.

**Unknown / blocked:** hardware presence is unknown, no NFC tag/test app is available, or the menu/dumps cannot be accessed. If hardware is confirmed absent, mark **N/A**, not fail.

### H-20 — FM radio (optional, low priority)

Test this only if FM radio is required for the port. The hardware source reports an FM tuner, but a base user report says it scans with no audio path.

**Commands (host):**

```bash
adb shell pm list packages | grep -i -E 'fm|radio' > "$LOG/H-20-packages.txt" 2>&1
adb shell dumpsys audio > "$LOG/H-20-audio.txt" 2>&1
adb logcat -b all -d -v threadtime | grep -i -E 'Fm|FMRadio|radio|RDS|AudioPolicy' > "$LOG/H-20-logcat.txt" 2>&1
```

**Steps:**

1. Plug in a wired headset (often used as the FM antenna). Open the FM radio app if the build provides one; record the package name/version.
2. Scan for stations, tune a known local station in a strong-signal area, and listen for audio through the headset; test speaker output if the app supports it.
3. Test recording or RDS only if advertised and useful. Save a screenshot/logcat.
4. Record whether scanning works, whether audio works, and whether audio is only on one route.

**Pass:** the FM app tunes stations and plays clear audio through the supported output path, with scanning working.

**Partial:** scanning/tuning works but audio is missing or limited to one route (the reported base behavior), with the split stated.

**Fail:** the FM app crashes, cannot tune, or produces no audio at all.

**Unknown / blocked:** no FM app in the build, no headset/strong local station, or FM is out of scope for this test cycle. Record "not tested" rather than fail when the test cannot be run.

## 5. Cross-cutting checks

### X-01 — First boot, stability, reboot cycles, and SELinux

Run after flashing (or first boot of a new build) and again at the end of the suite.

**Commands (host):**

```bash
adb wait-for-device
adb shell getprop sys.boot_completed | tee "$LOG/X-01-boot-completed.txt"
adb shell getprop ro.boot.selinux | tee "$LOG/X-01-boot-selinux-prop.txt" 2>&1
adb shell getenforce | tee "$LOG/X-01-enforcing.txt" 2>&1
adb shell uptime | tee "$LOG/X-01-uptime.txt"
adb shell dumpsys activity processes | grep -E 'mHomeProcess|system_server|oom' | head -n 40 > "$LOG/X-01-processes.txt" 2>&1
adb logcat -b all -d -v threadtime > "$LOG/X-01-logcat.txt" 2>&1
```

`getenforce`/`dmesg` or log buffers may be restricted; record exact errors. `dmesg` and `/proc/last_kmsg` usually need root or TWRP; do not root the ROM for this check.

**Steps:**

1. Record the time from first boot/power-on to a usable home screen or lock screen. Expect first boot to take several minutes; do not interrupt it during the observation window.
2. Confirm SetupWizard/launcher opens, screen unlocks, and a basic app opens.
3. Run normal use for **30 minutes**: browser, Settings, camera, audio, rotate/sleep/wake, and a few app switches. Keep a timer; record any reboot, freeze, crash dialog, or loss of ADB.
4. Check `sys.boot_completed`, `uptime`, and logcat for `FATAL EXCEPTION`, `system_server` crash, watchdog, repeated ANRs, or `avc: denied` messages. Record SELinux state: **Enforcing** is expected for this project. A permissive state is a finding; do not silently accept it.
5. Reboot three times (power menu or `adb reboot`). After each reboot, wait for ADB and poll until boot completes:
   ```bash
   adb wait-for-device
   while [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do sleep 2; done
   echo "boot complete $(date -u +%Y-%m-%dT%H:%M:%SZ)"
   ```
   Record the time to usable UI and any crash on each cycle.
6. If a build fails to boot: try ADB; if ADB works, save logcat. If not, boot TWRP and pull `/data/system/dropbox`, `/data/tombstones`, `/data/anr`, and any available kernel log (root/TWRP context only), then restore the verified backup. Record exactly what was captured.

**Pass:** boots to a usable UI within a reasonable recorded time, runs 30 minutes without reboot/freeze/system crash loop, completes three reboot cycles, and SELinux is Enforcing with no critical fatal errors.

**Partial:** boots and is usable but shows a documented stability failure, non-enforcing SELinux, or one failed reboot cycle with recovery; state the issue and log evidence.

**Fail:** boot loop, black screen, setup/launcher crash loop, ADB loss with no usable UI, or repeated system server/watchdog crashes.

**Unknown / blocked:** no flashable build or backup, or logs cannot be captured. Never label an untested build as booting.

### X-02 — Memory and performance on 1.5 GB RAM

**Commands (host):**

```bash
adb shell cat /proc/meminfo | head -n 12 | tee "$LOG/X-02-meminfo.txt"
adb shell cat /proc/swaps 2>&1 | tee "$LOG/X-02-swaps.txt"
adb shell dumpsys meminfo > "$LOG/X-02-meminfo.txt" 2>&1
adb shell dumpsys activity processes | head -n 80 > "$LOG/X-02-processes.txt" 2>&1
```

**Steps:**

1. After a fresh boot and after 5 minutes idle, record MemTotal, MemFree, MemAvailable, Cached/Swap, and `dumpsys meminfo` totals. Confirm the actual installed RAM; 1.5 GB is the expected value, not a pass criterion by itself.
2. Open the launcher, Settings, a browser, a camera/gallery app, and a music/audio app. Switch among them 5–10 times. Watch for launcher redraw/reload, app reloads, ANRs, or low-memory kills.
3. Time a cold start for Settings and the launcher (or record qualitatively if timing is not repeatable). Note stutters during scrolling and animation on the Mali-400 path.
4. Compare base and MIUI builds with the same steps. Record actual measurements; do not invent a speed claim.

**Pass:** memory totals match the unit, basic multi-app use is usable without repeated launcher reloads, ANRs, or low-memory crash loops, and measurements are recorded for comparison.

**Partial:** usable but shows frequent launcher reloads or slow app kills under light load; state frequency and measured free memory.

**Fail:** system becomes unusable or crashes/ANRs repeatedly under basic use.

**Unknown / blocked:** the build does not boot or `dumpsys meminfo` is unavailable; record the error and use `/proc/meminfo` and UI observation.

## 6. Result rules

Use exactly one raw result per test for each run:

- **PASS** — every acceptance subcheck for that row succeeds consistently in this run, and the evidence is saved.
- **PARTIAL** — some subchecks pass and others fail or are blocked/untested; write the exact split. In [compatibility.md](compatibility.md), use **Partially working** only after the split is documented and the repeated-test rule is met.
- **FAIL** — the feature does not work, crashes, or fails its core acceptance check.
- **BLOCKED** — the test could not be performed because equipment, a second phone, a SIM, a test tag, or a working call path was unavailable. This is not a pass or a failure of the ROM.
- **NOT RUN** — the test was not attempted. This is the current state of every row in this suite.
- **N/A** — the hardware is confirmed absent (for example NFC not fitted or no second SIM slot). This is outside the three compatibility statuses.

A **PASS** in one run is not enough to say a feature is fully **Working** in [compatibility.md](compatibility.md). Repeat the test in at least two separate runs (one after a reboot) with the build ID/date/evidence recorded. Keep third-party claims separate from project results. Never write a result in [compatibility.md](compatibility.md) from this document until the test has actually run.

## 7. Evidence and log template

Save one Markdown file per run outside Git, for example `~/j3xnlte-test-logs/<STAMP>/run.md`, and keep the logs/screenshots beside it. Copy this template and fill it in from real observations only.

```markdown
# SM-J320FN hardware test run — <YYYY-MM-DD>

## Run metadata
- Date/time start (UTC):
- Tester:
- Build type: LineageOS 16 base / MIUI 11 port / other (name):
- Build ID / display ID:
- Build file name:
- Build SHA-256:
- Base manifest/project commit:
- Donor build (MIUI only):
- Kernel (`uname -a`):
- Device model: SM-J320FN / SM-J320FN/DD
- Codename (`ro.product.device`):
- Serial: REDACTED
- Stock firmware/build before flash:
- TWRP/recovery version:
- Base/port flash method (clean/dirty):
- SIM / carrier / APN (no phone numbers):
- Wi-Fi AP band (2.4 GHz) / SSID redacted:
- microSD card (model/capacity, portable/adopted):
- Headset / Bluetooth device:
- Charger/cable:
- Battery at start / end (% and temperature):
- SELinux state at boot (`getenforce`):
- Previous known issues:

## Safety gate before flashing
- [ ] Backup Nandroid verified and stored off phone
- [ ] Raw EFS/modem/NV backup stored off phone
- [ ] Test restore passed
- [ ] Exact stock firmware saved
- [ ] Device/model/build SHA-256 checked

## Results summary
| Test | Feature | Result (PASS/PARTIAL/FAIL/BLOCKED/NOT RUN/N/A) | Repetitions | Evidence file(s) |
| --- | --- | --- | --- | --- |
| H-01 | Display | | | |
| H-02 | Touchscreen | | | |
| H-03 | Brightness | | | |
| H-04 | Audio | | | |
| H-05 | Microphone | | | |
| H-06 | Camera | | | |
| H-07 | Wi-Fi | | | |
| H-08 | Bluetooth | | | |
| H-09 | SIM detection | | | |
| H-10 | Mobile network | | | |
| H-11 | Calls and SMS | | | |
| H-12 | Mobile data | | | |
| H-13 | GPS | | | |
| H-14 | Sensors | | | |
| H-15 | Internal storage | | | |
| H-16 | SD card | | | |
| H-17 | Charging | | | |
| H-18 | Battery reporting | | | |
| H-19 | NFC (if present) | | | |
| H-20 | FM radio (optional) | | | |
| X-01 | Boot/stability/SELinux | | | |
| X-02 | Memory/performance | | | |

## Detailed result entry (copy per test)

### <TEST ID> — <Feature> — <RESULT>
- Time start/end (UTC):
- Build ID / SHA-256:
- Repetitions (run number of required two):
- Preconditions/setup:
- Exact steps:
- Expected result:
- Observed result (factual, with times/values):
- Pass/partial/fail/blocked split (if any):
- Evidence files (logs/screenshots/recordings):
- Errors or warnings (exact text):
- Limitations / what was not tested:
- Comparison with previous run:
```

## 8. Compact result table for updating compatibility.md later

Fill this table only after a real run on the physical phone. The current state is **NOT RUN** for every row; do not copy blank or guessed results into [compatibility.md](compatibility.md).

| Feature | Test ID | Result (this run) | Two-run pass? | Build ID | Date (UTC) | Evidence file | Compatibility status to apply |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Display | H-01 | | | | | | |
| Touchscreen | H-02 | | | | | | |
| Brightness | H-03 | | | | | | |
| Audio | H-04 | | | | | | |
| Microphone | H-05 | | | | | | |
| Camera | H-06 | | | | | | |
| Wi-Fi | H-07 | | | | | | |
| Bluetooth | H-08 | | | | | | |
| SIM detection | H-09 | | | | | | |
| Mobile network | H-10 | | | | | | |
| Calls and SMS | H-11 | | | | | | |
| Mobile data | H-12 | | | | | | |
| GPS | H-13 | | | | | | |
| Sensors | H-14 | | | | | | |
| Internal storage | H-15 | | | | | | |
| SD card | H-16 | | | | | | |
| Charging | H-17 | | | | | | |
| Battery reporting | H-18 | | | | | | |
| NFC (if present) | H-19 | | | | | | |
| FM radio | H-20 | | | | | | |

Rules for the last column: apply **Working** only after the acceptance test passes more than once with evidence; apply **Partially working** only with a documented subcheck split after repetition; keep **Not working** until then. Record NFC or a missing second SIM slot as **N/A** outside the three statuses. Also record the test date, build ID, ZIP SHA-256, base/donor commit, repetitions, exact steps, log excerpt, and known limitations in [compatibility.md](compatibility.md), as required by its status rule.

## 9. Related documents

- [compatibility.md](compatibility.md) — three-status compatibility table and risk register.
- [hardware.md](hardware.md) — documented hardware specifications and on-device verification commands.
- [porting-guide.md](porting-guide.md) — P0 safety gate, staged port plan, rollback, and packaging requirements.
- [build-guide.md](build-guide.md) — pinned base build instructions and validation checklist.
- [android9-base.md](android9-base.md) — base evidence, source commits, kernel, partitions, and gaps.
- [architecture.md](architecture.md) — component ownership, boot flow, signing, and SELinux design.
- [donor-research.md](donor-research.md) — Xiaomi donor comparison, sizes, and licence limits.
- [TODO.md](../TODO.md) — milestones, gates, and immediate next actions.
