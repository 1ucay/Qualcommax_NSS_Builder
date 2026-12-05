# Qualcommax PPE-NSS Builder

Custom Xiaomi AX3600 (qualcommax/ipq807x) images built from [OpenWrt PPE-NSS](https://github.com/JuliusBairaktaris/openwrt-ppe-nss) and [NSS packages](https://github.com/JuliusBairaktaris/nss-packages/tree/ppe-nss).

[Builds](https://github.com/1ucay/Qualcommax_NSS_Builder/actions/workflows/build.yml) · [Releases](https://github.com/1ucay/Qualcommax_NSS_Builder/releases) · [Upstream migration guide](https://github.com/JuliusBairaktaris/openwrt-ppe-nss/wiki/Migrating-from-edma-nss)

## Flavours

- `ppe-nss`: full router image, including WireGuard, adblock-fast, DoH, openNDS, mwan3, Tailscale and its LuCI app, SNMP tools, collectd/Statistics, LuCI Commands and mDNS repeater.
- `ppe-nss-dumb`: same PPE/NSS Wi-Fi base, without the router extras. DAWN, ttyd, LuCI file manager and network diagnostics are shared; the Dumb AP adds an SNMPv3-capable agent. This is a package-minimal image, not a preconfigured bridge; configure LAN, management IP, VLANs and DHCP appropriately.

Both carry NSS Wi-Fi firmware 12.5 (default) and 11.4 (802.11s mesh). Wired flows use the kernel PPE, not ECM. Wi-Fi offload can be switched independently.

The custom dashboard and site-specific configuration are maintained separately; this public firmware contains no private credentials, hostnames, device inventory or dashboard snapshots. Legacy Trafficctl and the stock go2rtc/FFmpeg packages are not bundled. The custom camera runtime is deployed separately with the dashboard.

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

The existing weekly schedule and manual dispatch build both AX3600 flavours. The `default` matrix job applies `devices/common/config.extras`; `dumb` adds `devices/common/config.dumb` (SNMP agent). The existing strict defconfig verification remains enabled. The PPE SQM feed patch is scoped to `ppe-nss`. Each successful run publishes both prereleases and retains the two newest per new prefix. Legacy EDMA releases are no longer rebuilt and this fork retires their release entries only after both new images build and publish successfully. Keep a local known-good rollback image until hardware validation of the PPE migration. The previous sources and workflows are retained in `archive/edma-nss-20261129`.

Sysupgrade images, checksums, build configuration and exact installed-package manifests are published; no matching APK repository is provided by this workflow. Kernel modules must match the running kernel; do not install incompatible official snapshot kmods. The old architecture/customization documents describe the archived EDMA builder and are not migration instructions.

Upstream credits: JuliusBairaktaris, OpenWrt, Ansuel, qosmio and contributors. GPL-2.0.
## GS1900-8HP B2 switch (Realtek)

A separate [switch ImageBuilder workflow](https://github.com/1ucay/Qualcommax_NSS_Builder/actions/workflows/build-switch.yml) assembles the official `realtek/rtl838x` snapshot for the exact `zyxel_gs1900-8hp-b2` hardware profile, including SNMPv3, LLDP, RSTP, PoE, LuCI, collectd and network diagnostics. The build checks all requested packages against the image manifest, verifies the official ImageBuilder checksum and requires at least 2 MiB nominal flash-partition space for the overlay. Private monitoring/SSO scripts, keys and site configuration stay in local backups. This is separate from the AX3600 PPE-NSS builds; GS1900 images are prereleases until hardware validation. Do not use an AX3600 image or a GS1900 image for another revision.
