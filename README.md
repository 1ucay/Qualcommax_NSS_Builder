# Qualcommax PPE-NSS Builder

Custom Xiaomi AX3600 (qualcommax/ipq807x) images built from [OpenWrt PPE-NSS](https://github.com/JuliusBairaktaris/openwrt-ppe-nss) and [NSS packages](https://github.com/JuliusBairaktaris/nss-packages/tree/ppe-nss).

[Builds](https://github.com/1ucay/Qualcommax_NSS_Builder/actions/workflows/build.yml) · [Releases](https://github.com/1ucay/Qualcommax_NSS_Builder/releases) · [Upstream migration guide](https://github.com/JuliusBairaktaris/openwrt-ppe-nss/wiki/Migrating-from-edma-nss)

## Flavours

- `ppe-nss`: full router image, including WireGuard, adblock-fast, DoH, openNDS, mwan3 and trafficctl.
- `ppe-nss-dumb`: same PPE/NSS Wi-Fi base, without the router extras. DAWN, ttyd and LuCI file manager are shared. This is a package-minimal image, not a preconfigured bridge; configure LAN, management IP, VLANs and DHCP appropriately.

Both carry NSS Wi-Fi firmware 12.5 (default) and 11.4 (802.11s mesh). Wired flows use the kernel PPE, not ECM. Wi-Fi offload can be switched independently.

## Migration

Initial builds are prereleases. Keep a working EDMA-NSS sysupgrade image and a local configuration backup. First test on a wired-connected Dumb AP with physical access. Use a fresh sysupgrade without keeping settings for the first EDMA-to-PPE migration. Reconfigure management IP, bridge/VLANs, Wi-Fi, country and passwords; do not restore obsolete NSS, ECM, NSS QoS or SQM settings wholesale. PPE SQM uses `hw_ppe.qos`. Do not use forced sysupgrade. Verify the SHA256 and image compatibility before flashing.

For mesh offload:

```sh
uci set nss-wifi.general.firmware='11.4'
uci commit nss-wifi
reboot
```

To disable Wi-Fi offload: set `nss-wifi.general.offload='0'`, commit and reboot. Wired offload is configured in firewall4. Use `ppe-help` and debugfs for diagnostics. Both images include SLUB and PSI diagnostics, without default-on SLUB checking.

## Build

The existing weekly schedule and manual dispatch build both AX3600 flavours. The `default` matrix job applies `devices/common/config.extras`; `dumb` uses only the common and device configs. The existing strict defconfig verification remains enabled. The PPE SQM feed patch is scoped to `ppe-nss`. Each successful run publishes both prereleases and retains the two newest per new prefix. Legacy EDMA releases are not pruned by these prefixes. The previous sources and workflows are retained in `archive/edma-nss-20261129`.

Only sysupgrade images, checksums and build configuration are published; no matching APK repository is provided by this workflow. Kernel modules must match the running kernel; do not install incompatible official snapshot kmods. The old architecture/customization documents describe the archived EDMA builder and are not migration instructions.

Upstream credits: JuliusBairaktaris, OpenWrt, Ansuel, qosmio and contributors. GPL-2.0.
