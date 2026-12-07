#!/system/bin/sh
# Magisk does not auto-load sepolicy.rule; apply it live during install.
if [ -x /data/adb/magisk/magiskpolicy ]; then
  /data/adb/magisk/magiskpolicy --live \
    "allow system_suspend sysfs:dir search" \
    "allow system_suspend sysfs:file { getattr open read }" 2>/dev/null
fi
exit 0
