#!/system/bin/sh
# RidhzxLabs Malachite Suspend Fix - runtime service
# Runs with root from KernelSU / APatch / Magisk.

LOG=/data/adb/forced-suspend.log

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 5
done

# Framework-side settings that make idle/suspend possible.
settings put secure doze_enabled 1 2>/dev/null
settings put global mobile_data_always_on 0 2>/dev/null
settings put global wifi_sleep_policy 0 2>/dev/null

# Keep push / calls / SMS responsive while dozing.
dumpsys deviceidle whitelist +com.google.android.gms >/dev/null 2>&1
dumpsys deviceidle whitelist +com.android.messaging >/dev/null 2>&1

sleep 30
echo "$(date) boot=$(cat /proc/sys/kernel/random/boot_id) reason=$(getprop ro.boot.bootreason) service started" >> "$LOG"

while :; do
  wake=$(dumpsys power 2>/dev/null | grep -m1 -o 'mWakefulness=[A-Za-z]*' | cut -d= -f2)
  call=$(dumpsys telephony.registry 2>/dev/null | grep -m1 'mCallState=' | grep -oE '[0-9]+' | head -1)

  # Only when the screen is off and no call is active.
  if [ "$wake" = "Dozing" ] && [ "$call" = "0" ]; then
    echo "$(date) forcing s2idle" >> "$LOG"
    echo freeze > /sys/power/state 2>/dev/null
    echo "$(date) resumed" >> "$LOG"
  fi

  sleep 45
done
