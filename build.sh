#!/bin/bash
# Builds the Lime Linux ISO. Run as root inside Arch Linux (the GitHub workflow does this).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=/tmp/lime-build
repo=$work/repo
profile=$work/profile

pacman -Syu --noconfirm --needed archiso base-devel

rm -rf "$work"; mkdir -p "$repo"
cp -r "$here/packages" "$work/packages"

# 1. Build Lime's own packages into a local repository
id builder >/dev/null 2>&1 || useradd -m builder
chown -R builder "$work/packages" "$repo"
for p in lime-release lime-desktop lime-live; do
  (cd "$work/packages/$p" && runuser -u builder -- env PKGDEST="$repo" makepkg -f --nodeps)
done
repo-add "$repo/lime.db.tar.gz" "$repo"/*.pkg.tar.zst

# 2. Start from the official archiso template and turn it into Lime
cp -r /usr/share/archiso/configs/releng "$profile"
cat "$here/packages.extra" >> "$profile/packages.x86_64"
# Explicit choices, so pacman does not pick the first provider on its own
printf '%s\n' pipewire-jack qt6-multimedia-ffmpeg tesseract-data-eng tesseract-data-rus tesseract-data-ukr \
  >> "$profile/packages.x86_64"
sort -u -o "$profile/packages.x86_64" "$profile/packages.x86_64"
# The template ships the text-only VirtualBox tools, which clash with the desktop ones
sed -i '/^virtualbox-guest-utils-nox$/d' "$profile/packages.x86_64"

cat >> "$profile/pacman.conf" <<EOF

[lime]
SigLevel = Optional TrustAll
Server = file://$repo
EOF

sed -i \
  -e 's/^iso_name=.*/iso_name="limelinux"/' \
  -e 's/^iso_label=.*/iso_label="LIME_$(date +%Y%m)"/' \
  -e 's/^iso_publisher=.*/iso_publisher="Lime Linux <https:\/\/limelinux.org>"/' \
  -e 's/^iso_application=.*/iso_application="Lime Linux Live"/' \
  -e 's/^install_dir=.*/install_dir="lime"/' \
  "$profile/profiledef.sh"

# Boot menus
grep -rlI "Arch Linux" "$profile/efiboot" "$profile/syslinux" "$profile/grub" \
  | xargs sed -i 's/Arch Linux/Lime Linux/g'
cp "$here/assets/splash.png" "$profile/syslinux/splash.png"

# Live system
root=$profile/airootfs
echo lime > "$root/etc/hostname"
printf 'Welcome to Lime Linux\n' > "$root/etc/motd"
install -Dm644 "$here/assets/wallpaper.png" "$root/usr/share/wallpapers/lime.png"

sys=$root/etc/systemd/system
rm -rf "$sys/getty@tty1.service.d"
# No SSH or second network manager in a desktop system
find "$sys" -depth \( -name 'sshd.service' -o -name 'iwd.service' -o -name 'systemd-networkd*' \
  -o -name 'ModemManager.service' \) -exec rm -rf {} +
mkdir -p "$sys/multi-user.target.wants"
ln -sf /usr/lib/systemd/system/graphical.target "$sys/default.target"
ln -sf /usr/lib/systemd/system/sddm.service "$sys/display-manager.service"
for s in NetworkManager bluetooth docker vboxservice; do
  ln -sf "/usr/lib/systemd/system/$s.service" "$sys/multi-user.target.wants/$s.service"
done

mkdir -p "$here/out"
mkarchiso -v -w "$work/iso" -o "$here/out" "$profile"
