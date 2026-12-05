#!/usr/bin/env bash
# Build the exact B2 hardware profile using the official OpenWrt ImageBuilder.
# No private config or keys are included in the public image.
set -euo pipefail

base=https://downloads.openwrt.org/snapshots/targets/realtek/rtl838x
profile=zyxel_gs1900-8hp-b2
archive=openwrt-imagebuilder-realtek-rtl838x.Linux-x86_64.tar.zst
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
: "${OUTPUT_DIR:?OUTPUT_DIR required}"
mkdir -p "$OUTPUT_DIR"
output=$(cd -- "$OUTPUT_DIR" && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"

fetch() { curl --fail --location --retry 4 --retry-delay 5 --connect-timeout 20 --max-time 600 "$base/$1" -o "$1"; }
fetch profiles.json
fetch sha256sums
fetch "$archive"
for f in profiles.json "$archive"; do
  sha=$(awk -v f="$f" '$2==f || $2=="*" f {print $1}' sha256sums)
  [[ "$sha" =~ ^[0-9a-f]{64}$ ]] || { echo "Missing checksum: $f" >&2; exit 1; }
  printf '%s  %s\n' "$sha" "$f" | sha256sum -c -
done
revision=$(jq -er '.version_code' profiles.json)
[[ $(jq -r '.target' profiles.json) == realtek/rtl838x ]]
jq -e --arg p "$profile" '.profiles[$p].supported_devices | index("zyxel,gs1900-8hp-b2") != null' profiles.json >/dev/null
limit=$(jq -er --arg p "$profile" '.profiles[$p].file_size_limits.image' profiles.json)
# Retain at least 2 MiB of nominal partition space for overlay/configuration.
reserve=$((2 * 1024 * 1024))
[[ "$limit" =~ ^[0-9]+$ && "$limit" -gt "$reserve" ]]

tar --zstd -xf "$archive"
shopt -s nullglob
builders=(openwrt-imagebuilder-realtek-rtl838x*)
ib=()
for candidate in "${builders[@]}"; do [[ ! -d "$candidate" ]] || ib+=("$candidate"); done
[[ ${#ib[@]} -eq 1 ]] || { echo 'Unexpected ImageBuilder archive layout' >&2; exit 1; }
mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' "$repo/devices/$profile/packages.txt")
for pkg in "${packages[@]}"; do [[ "$pkg" =~ ^-?[a-zA-Z0-9_.+-]+$ ]] || { echo 'Invalid package name' >&2; exit 1; }; done
# No package source or kernel ABI is forced, and APK verification is left on.
make -C "${ib[0]}" image PROFILE="$profile" PACKAGES="${packages[*]}"

out="${ib[0]}/bin/targets/realtek/rtl838x"
images=("$out"/*-"$profile"-squashfs-sysupgrade.bin)
manifests=("$out"/*-"$profile".manifest)
[[ ${#images[@]} -eq 1 && ${#manifests[@]} -eq 1 ]] || { echo 'Expected exactly one B2 sysupgrade image and manifest' >&2; exit 1; }
size=$(stat -c %s "${images[0]}")
(( size <= limit - reserve )) || { echo "Image $size bytes leaves less than $reserve nominal overlay bytes (limit $limit)" >&2; exit 1; }
for pkg in "${packages[@]}"; do
  [[ "$pkg" != -* ]] || continue
  awk -v name="$pkg" '$1 == name { found=1 } END { exit !found }' "${manifests[0]}" || { echo "Required package missing: $pkg" >&2; exit 1; }
done
# Validate the produced profile and metadata if available; the manifest is always required.
if [[ -f "$out/profiles.json" ]]; then
  jq -e --arg p "$profile" '.profiles[$p].supported_devices | index("zyxel,gs1900-8hp-b2") != null' "$out/profiles.json" >/dev/null
  [[ $(jq -r '.version_code' "$out/profiles.json") == "$revision" ]] || { echo 'Snapshot changed during build; retry' >&2; exit 1; }
  cp "$out/profiles.json" "$output/profiles.json"
fi
cp "${images[0]}" "$output/"
cp "${manifests[0]}" "$output/packages-$profile.manifest"
cp "$repo/devices/$profile/packages.txt" "$output/requested-packages.txt"
if [[ -f "$out/config.buildinfo" ]]; then cp "$out/config.buildinfo" "$output/config-$profile.buildinfo"; fi
cp profiles.json "$output/upstream-profiles.json"
(
  cd "$output"
  sha256sum -- ./*-"$profile"-squashfs-sysupgrade.bin > sha256sums-"$profile".txt
)
printf '%s\n' "$revision" > "$output/revision.txt"
printf '%s\n' "$size" > "$output/image-size.txt"
printf '%s\n' "$limit" > "$output/image-limit.txt"
printf '%s\n' "Verified $profile: $revision, $size bytes, nominal remaining $((limit - size)) bytes"
