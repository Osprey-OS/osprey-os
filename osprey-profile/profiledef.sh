#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="osprey-os"
iso_label="OSPREY_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Osprey OS"
iso_application="Osprey OS Purple Team Live/Install ISO"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="osprey"
buildmodes=('iso')
# GRUB for UEFI Live ISO + unified Syslinux for BIOS (no systemd-boot / no efiboot/).
# Note: archiso 80+ (repo ships 92-1) unified bios.syslinux.{mbr,eltorito} into
# `bios.syslinux` and uefi-x64.grub.{esp,eltorito} into `uefi.grub`.
bootmodes=(
  'bios.syslinux'
  'uefi.grub'
)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# Use xz + x86 BCJ (same as Athena OS) so the ISO stays under GitHub Releases' 2 GiB limit.
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:600"
  ["/etc/gshadow"]="0:0:600"
  ["/etc/sudoers.d"]="0:0:750"
  ["/etc/sudoers.d/g_wheel"]="0:0:440"
  ["/etc/polkit-1/rules.d"]="0:0:750"
  ["/root"]="0:0:700"
  ["/root/.automated_script.sh"]="0:0:755"
  ["/usr/local/bin/rebuild-ukis"]="0:0:755"
)
