# RidhzxLabs Malachite Suspend Fix

A tiny root module that makes an Android phone **actually suspend** when the
screen is off, so `suspend_stats/success` increases and Battery stats starts
counting deep sleep — **without turning off WiFi, mobile data, calls, alarms or
push notifications**.

Tested on: **Redmi Note 14 Pro 5G / POCO X7 (`malachite`)**, crDroid 13.2
(Android 17), kernel `6.1.193-android14-11-Luminaire`. Should work on other
MT6878 devices with a GKI kernel that has `CONFIG_SUSPEND=y`.

---

## Problem

On some OOS/AOSP ports for `malachite`, the framework enters Doze but the
kernel never suspends:

- `/sys/power/suspend_stats/success` stays `0`
- Battery screen shows **Deep sleep 0%**
- `/sys/power/mem_sleep` only lists `[s2idle]`
- `dmesg` shows MediaTek SPM aborting with `WLAN timeout`,
  `disp_crtc0_wakelock`, `auxadc`, `type_c_port0`, `timesync`, etc.

This is **not** a broken ROM and **not** a root-manager issue. The vendor
drivers hold wake sources that Android never releases, so Linux suspend is
never requested. The module asks the kernel to suspend directly, but only when
it is safe.

---

## How it works

`service.sh` runs after boot and:

1. Sets framework values that allow idle:
   - `secure doze_enabled=1`
   - `global mobile_data_always_on=0`
   - `global wifi_sleep_policy=0`
   - whitelists `com.google.android.gms` and `com.android.messaging`
2. Every 45 seconds, checks:
   - `PowerManagerService` wakefulness is `Dozing` (screen off)
   - no active call (`mCallState=0`)
3. If both are true, writes `freeze` to `/sys/power/state`, forcing a real
   **suspend-to-idle** cycle.

During suspend the SoC is frozen; it resumes from normal wake sources:

- power button / double-tap-to-wake / raise-to-wake / touch
- modem IRQ for incoming calls and SMS
- WiFi WoW / GCM for WhatsApp, Telegram, Gmail and other push notifications
- RTC wake alarms set by the Clock app

Because the kernel really suspends, `realtime` and `uptime` diverge and Battery
stats records deep sleep correctly.

`sepolicy.rule` / `customize.sh` adds the SELinux permission for
`system_suspend` to read `/sys` wakeup-source stats, removing avc denials such
as `scontext=u:r:system_suspend:s0 tcontext=u:object_r:sysfs:s0`.

---

## Compatibility

| Root manager | SELinux handling | Notes |
| --- | --- | --- |
| **KernelSU** | auto-loads `sepolicy.rule` | Fully supported, recommended |
| **APatch** | auto-loads `sepolicy.rule` | Fully supported |
| **Magisk** | `customize.sh` calls `magiskpolicy --live` | `service.sh` works normally |

Requirements:

- Android 10+ (tested on Android 17)
- arm64 device with root
- Kernel with `CONFIG_SUSPEND=y` and `/sys/power/state` supporting `freeze`
- Works on GKI and vendor kernels

---

## Installation

1. Download the latest module ZIP from **Releases**.
2. Install from storage in KernelSU / APatch / Magisk manager.
3. Reboot.
4. (Optional but useful) Unplug the charger once so battery stats starts a new
   cycle.

No magisk module needs to be flashed in recovery manually.

---

## Verification

After locking the screen for a few minutes:

```sh
su
cat /sys/power/suspend_stats/success          # should increase
cat /data/adb/forced-suspend.log              # forcing s2idle / resumed lines
dumpsys batterystats | grep "Time on battery"
```

A healthy result looks like:

```
Time on battery: 13m realtime, 9m33s uptime
```

That means about 27% of the time was spent suspended.

For the list of wakeup sources preventing longer suspend:

```sh
su
mount -t debugfs debugfs /sys/kernel/debug
cat /sys/kernel/debug/wakeup_sources
```

---

## What it changes

- Adds two SELinux allow rules for `system_suspend`.
- Writes three global/secure settings listed above.
- Whitelists GMS and Messaging in device idle.
- Forces `freeze` suspend only while the device is screen-off and not in a call.
- Writes logs to `/data/adb/forced-suspend.log`.

It **does not** disable WiFi, mobile data, NFC, DT2W, raise-to-wake, pocket
mode, or any app. No system partition files are modified.

---

## Limitations / FAQ

**Deep sleep still shows 0% in Settings.**
Battery stats are calculated per unplug cycle. Close and reopen Battery, or
unplug/replug once. Trust `realtime vs uptime` in `dumpsys batterystats`.

**Suspend only lasts a few seconds.**
Vendor wake sources such as `type_c_port0`, `charger suspend wakelock`,
`disp_crtc0_wakelock`, `WLAN timeout` or `auxadc` are waking the device. The
module retries after 45 seconds. This is a kernel-driver issue and cannot be
fixed from a root module; the module still improves sleep time substantially.

**Will calls/notifications be delayed?**
No. Calls and alarms use modem/RTC wake sources; push uses GCM/WiFi WoW. WiFi
stays associated and only sleeps between DTIM beacons.

**Does it work on non-malachite devices?**
Likely yes on any device with `CONFIG_SUSPEND=y` and the same wakelock problem,
but only `malachite` is tested.

---

## Uninstall

Disable/remove the module in the root manager and reboot. To restore the
settings manually:

```sh
su
settings put secure doze_enabled 0
settings put global mobile_data_always_on 1
settings put global wifi_sleep_policy 2
rm -f /data/adb/forced-suspend.log
```

---

## Credits

- **RidhzxLabs** — module, device tree and testing.
- Linux kernel documentation on system sleep states.
- Upstream MediaTek `mt76` suspend fixes and MT6375 AUXADC wake patches that
  describe the same class of wake-source problem.

License: MIT. Use at your own risk; root access can void warranty.
