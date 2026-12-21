#!/bin/bash
# Build the MediaTek MT7921U (0e8d:7961) USB Wi-Fi driver as out-of-tree modules
# for the Orange Pi Zero 3W vendor kernel (6.6.98-sun60iw2), which ships with
# CONFIG_MT7921U disabled. Run on the Pi as root:  sudo bash build-mt7921u.sh
set -euo pipefail

KVER="$(uname -r)"
KBASE="${KVER%%-*}"                       # e.g. 6.6.98
WORK=/usr/src/mt7921u-build
KDIR="/lib/modules/$KVER/build"

echo "== Kernel: $KVER (source base $KBASE)"

# 1) Kernel headers: the image ships the matching .deb, usually in /opt
if [ ! -e "$KDIR/Makefile" ]; then
    DEB="$(find /opt /root /home /usr/src -maxdepth 3 -name 'linux-headers-*sun60iw2*.deb' 2>/dev/null | head -n1 || true)"
    if [ -n "$DEB" ]; then
        echo "== Installing headers from $DEB"
        dpkg -i "$DEB"
    else
        echo "== Trying headers from the Orange Pi apt repo"
        apt-get update
        apt-get install -y linux-headers-current-sun60iw2
    fi
fi
[ -e "$KDIR/Makefile" ] || { echo "!! No kernel headers at $KDIR"; exit 1; }

# 2) Build tools
apt-get install -y build-essential bc flex bison libssl-dev libelf-dev wget xz-utils

# Make sure the header package's host tools (fixdep, modpost) are built for arm64
if [ ! -x "$KDIR/scripts/mod/modpost" ] || [ ! -x "$KDIR/scripts/basic/fixdep" ]; then
    echo "== Building header scripts"
    make -C "$KDIR" scripts
fi

# 3) Get the mt76 driver source matching this kernel version
mkdir -p "$WORK"
cd "$WORK"
if [ ! -d "linux-$KBASE/drivers/net/wireless/mediatek/mt76" ]; then
    echo "== Downloading linux-$KBASE source (only mt76 gets extracted)"
    wget -c "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-$KBASE.tar.xz"
    tar -xJf "linux-$KBASE.tar.xz" --wildcards "linux-$KBASE/drivers/net/wireless/mediatek/mt76/*"
fi
SRC="$WORK/linux-$KBASE/drivers/net/wireless/mediatek/mt76"

# 4) Build only what MT7921U needs
SYMS="CONFIG_MT76_CORE CONFIG_MT76_USB CONFIG_MT76_CONNAC_LIB CONFIG_MT792x_LIB CONFIG_MT792x_USB CONFIG_MT7921_COMMON CONFIG_MT7921U"
MAKEVARS=""
DEFS=""
for s in $SYMS; do
    MAKEVARS="$MAKEVARS $s=m"
    DEFS="$DEFS -D${s}_MODULE=1"
done

echo "== Building modules"
make -C "$KDIR" M="$SRC" $MAKEVARS KCFLAGS="$DEFS" -j"$(nproc)" modules

# 5) Install
DEST="/lib/modules/$KVER/updates/mt76"
mkdir -p "$DEST"
find "$SRC" -name '*.ko' -exec cp -v {} "$DEST/" \;
depmod -a "$KVER"

# 6) Firmware check (already in the image, but make sure)
if ! ls /lib/firmware/mediatek/WIFI_RAM_CODE_MT7961_1.bin* >/dev/null 2>&1; then
    echo "== Firmware missing, installing firmware-mediatek"
    apt-get install -y firmware-mediatek || apt-get install -y firmware-misc-nonfree
fi

# 7) Load it
modprobe mt7921u
sleep 3
echo "== Done. Wireless interfaces:"
ip -br link | grep -E '^wl' || true
dmesg | grep -iE 'mt7921|mt76' | tail -n 15
