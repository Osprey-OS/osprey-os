# Osprey OS — Build & Profile Guide

Osprey OS is a lean Purple Team pentesting and host-defense Linux distribution built on an **Athena/CachyOS (`x86-64-v3`) + BlackArch** base, with **GRUB** (+ Syslinux BIOS) for the Live ISO, **`dory`** as the installer (offering all 16 Athena OS desktop environments), and **Limine + Athena-style signed UKIs** for the installed system.

> **No `systemd-boot`:** There is intentionally no `efiboot/` directory or `systemd-boot` configuration anywhere in `osprey-profile/`.

## Layout

- `.gitignore` — ignores `work/`, `out/`, `*.iso`, and `makepkg` artifacts.
- `.agents/rules/osprey-os.md` — workspace rule enforcing CachyOS, Limine, lean BlackArch meta-packages, and safety constraints.
- `osprey-profile/` — `archiso` profile ready for `mkarchiso`:
  - `profiledef.sh` — uses `bios.syslinux.mbr`, `bios.syslinux.eltorito`, and `uefi.grub` (note: `archiso` 80+/92 replaced `uefi-x64.grub.esp` / `uefi-x64.grub.eltorito` with unified `uefi.grub`).
  - `pacman.conf` — build-time config with CachyOS v3, Arch, and BlackArch repos (uses inline `Server=` URLs and `Architecture = x86_64 x86_64_v3`).
  - `packages.x86_64` — lean base with `linux-aegis-offensive` (7.4.0, CachyOS-based kernel with pentesting/AppArmor configs), `limine`, `limine-mkinitcpio-hook`, `limine-snapper-sync`, `systemd-ukify`/`sbsigntools`/`sbctl`/`tpm2-tools`, wireless/monitor-mode essentials, `audit`/`bpf`/Qt6 runtime, and QEMU/KVM + Podman/Distrobox.
  - `grub/grub.cfg` & `grub/loopback.cfg` — UEFI Live ISO GRUB menus booting `vmlinuz-linux-aegis-offensive`.
  - `syslinux/` — legacy BIOS Syslinux menus.
  - `airootfs/etc/pacman.conf` & `airootfs/etc/pacman.d/*` — CachyOS v3, Arch, BlackArch, Athena (for DE configs), and Chaotic-AUR mirrorlists + keyring hook.
  - `airootfs/etc/default/limine` — defaults for `limine-mkinitcpio-hook`, `limine-snapper-sync`, `ESP_PATH="/efi"` (matching `dory`), and `ENABLE_ENROLL_LIMINE_CONFIG=yes`.
  - `airootfs/usr/local/bin/rebuild-ukis` — adapted from Athena OS `uki/rebuild-ukis` (MIT license preserved); auto-detects `/efi` (falling back to `/boot`), builds/signs UKIs (`ukify` + `sbsign` + optional TPM2 PCR measurement) into `<ESP>/EFI/Osprey/<kernel>.efi`, syncs Limine v12 `protocol: efi` entries into `<ESP>/limine.conf`, and re-enrolls Limine's config BLAKE2B checksum.
  - `airootfs/etc/pacman.d/hooks/{90-rebuild-ukis,95-amd-ucode,95-intel-ucode}.hook` — aligned pacman hooks calling `/usr/local/bin/rebuild-ukis` (skipped safely during Live ISO builds where `/etc/kernel/cmdline` is absent).
  - `airootfs/etc/sysctl.d/90-osprey-security.conf` — Purple Team `inotify`/eBPF/hardening defaults.
- `dory/` — Athena OS's Rust terminal installer modified to deploy **Limine + signed UKIs (+ shim MOK)** to `/efi` instead of `systemd-boot`, while keeping **all 16 Athena OS desktop environments**:
  - Athena-configured: GNOME (`athena-gnome-config`), KDE Plasma (`athena-plasma-base`), Cinnamon (`athena-cinnamon-base`), MATE (`athena-mate-base`), XFCE Refined (`athena-xfce-refined`), XFCE Picom (`athena-xfce-picom`), Bspwm (`athena-bspwm-config`).
  - Upstream Arch/CachyOS: Hyprland, Sway, i3, Budgie, LXQt, Awesome, Herbstluftwm, Enlightenment, Onyx.
- `meta-packages/` — PKGBUILDs for `osprey-recon`, `osprey-web`, `osprey-reversing`, and `osprey-defense`.

## Secure Boot (Installed System: Limine + Signed UKIs)

The **Live ISO** boots via unsigned GRUB (`uefi.grub`), so disable Secure Boot in UEFI while booting the USB.

On the **installed system**, Osprey OS uses Limine v12 to chainload Athena-style signed UKIs via `protocol: efi` (UEFI firmware verifies each UKI's `sbsign` signature directly, while `limine-enroll-config` verifies `limine.conf` via BLAKE2B):

1. Write your kernel command line to `/etc/kernel/cmdline` (e.g., `root=UUID=... rw quiet`).
2. Put UEFI into **Setup Mode** and enroll custom keys with `sbctl`:
   ```bash
   sudo sbctl create-keys
   sudo sbctl enroll-keys --microsoft   # keep --microsoft if dual-booting Windows
   ```
3. Provide signing keys at `/etc/secureboot/keys/MOK.key` and `/etc/secureboot/keys/MOK.crt` (or pass `SB_KEY`/`SB_CRT` pointing at your `sbctl` keys).
4. Build, sign, sync Limine entries, and enroll the `limine.conf` hash:
   ```bash
   sudo /usr/local/bin/rebuild-ukis
   ```
5. Re-enable Secure Boot in UEFI and confirm with `sudo sbctl status` and `sbverify --list /boot/EFI/Osprey/*.efi`.

## Manual Prerequisites (Run in Your Terminal)

1. Install build and UEFI testing tools:
   ```bash
   sudo pacman -S archiso qemu-full edk2-ovmf grub syslinux
   ```

2. Ensure your host keyring trusts CachyOS (and BlackArch if not already configured):
   ```bash
   sudo pacman-key --recv-keys F3B607488DB35A47 --keyserver keyserver.ubuntu.com
   sudo pacman-key --lsign-key F3B607488DB35A47
   ```
   *(If BlackArch is not yet configured on your host, import its keyring with `blackarch-keyring`.)*

3. *(Optional)* Verify `limine` resolves against your repos:
   ```bash
   pacman -Si limine
   ```

4. *(Optional)* Update checksums and build `linux-aegis-offensive` 7.4.0 (and/or the meta-packages):
   ```bash
   # Requires pacman-contrib for updpkgsums
   cd linux-aegis && updpkgsums && _processor_opt=generic makepkg -s && cd ..
   for pkg in meta-packages/osprey-*; do
     (cd "$pkg" && makepkg -s)
   done
   ```
   *(Publish built packages to a local repo such as `file:///opt/osprey-repo` and uncomment `[osprey-local]` in `osprey-profile/pacman.conf` before running `mkarchiso`.)*

## Build & UEFI Test (Run Manually)

```bash
sudo mkarchiso -v -w work/ -o out/ ./osprey-profile
run_archiso -u -i out/osprey-*.iso
```

### Verification Checklist

- `out/osprey-os-*.iso` builds without missing-package or permission errors.
- Booting with `run_archiso -u -i out/osprey-*.iso` opens the **GRUB** menu (no `systemd-boot`).
- Inside the live environment, `grep -rn "limine" /etc/calamares/modules/` confirms `limine` is active.
- After installing via `cachyos-calamares` onto a test disk, rebooting loads **Limine** with the `linux-cachyos` entry.

## Next Steps

- Build and package your modified `./dory/` (`cargo build --release`) into `/opt/osprey-repo` as `osprey-dory`, and uncomment it in `osprey-profile/packages.x86_64`. Do **not** install Athena's upstream `dory` package (it still deploys `systemd-boot`).
- Package your C++/Qt6 Osprey threat-detection app as `osprey-app` in `/opt/osprey-repo` and uncomment it in `osprey-profile/packages.x86_64`.
- Uncomment any out-of-tree DKMS wireless drivers your test adapters require.
