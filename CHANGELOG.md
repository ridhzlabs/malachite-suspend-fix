# Changelog

## 2.1

- Apply Doze / data / WiFi settings from `service.sh` on every boot.
- Whitelist GMS and Messaging for idle.
- Increase retry delay to 45s to avoid rapid zero-length suspend cycles.
- Add Magisk `customize.sh` for SELinux rules.
- Document support for KernelSU, APatch and Magisk.

## 2.0

- Merge forced suspend and SELinux fix into one module.
- Force s2idle when screen is off and no call is active.

## 1.0

- Initial SELinux allow rules for `system_suspend`.
