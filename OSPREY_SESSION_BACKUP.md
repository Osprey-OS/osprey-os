# Osprey OS — Session & Architecture Backup

> Saved from Antigravity session `daebf267-e4ba-4f80-9a74-dabeaf173bf1` on `2026-12-29`.
> Safe to upload to Gemini, NotebookLM, or a new Antigravity chat for full context. Contains **no secrets or tokens**.

## 1. Project Overview
- **Distro:** **Osprey OS** — lean Purple Team pentesting & host-defense Linux distribution.
- **Base:** Athena OS / CachyOS (`x86-64-v3`) + Arch + BlackArch + Chaotic-AUR.
- **Kernel:** `linux-aegis-offensive` **7.4.0** (CachyOS BORE base, `-O3`, `1000Hz`, `AppArmor` re-enabled, Kali WiFi injection patch rebased for Linux 7.4 `cfg80211_can_set_monitor_channel`). Optional `linux-aegis-hardened` supported.
- **Bootloaders (NO `systemd-boot`):**
  - **Live ISO:** GRUB (`uefi.grub`, unified bootmode in `archiso 92-1`) + legacy BIOS Syslinux (`bios.syslinux.mbr`, `bios.syslinux.eltorito`). No `efiboot/`.
  - **Installed System:** **Limine v12** on `/efi` chainloading Athena-style **signed UKIs** (`/efi/EFI/Osprey/<kernel>.efi`, `protocol: efi`) + `shim`/MOK Secure Boot + BLAKE2B config enrollment (`ENABLE_ENROLL_LIMINE_CONFIG=yes`) + optional TPM2 PCR measurement.
- **Installer:** Osprey's Limine-patched fork of Athena OS's Rust **`dory`** installer (`osprey-dory`), keeping **all 16 Athena OS desktop environments**:
  - Athena-configured (`[athena]`): GNOME, KDE Plasma, Cinnamon, MATE, XFCE Refined, XFCE Picom, Bspwm.
  - Upstream Arch/CachyOS: Hyprland, Sway, i3, Budgie, LXQt, Awesome, Herbstluftwm, Enlightenment, Onyx.
- **Security Meta-Packages:** `osprey-recon`, `osprey-web`, `osprey-reversing`, `osprey-defense` (plus `osprey-dory`).
- **Purple Team App:** Pairs with C++/Qt6 `osprey` threat-detection app (`fanotify`/`inotify`/eBPF ready via `etc/sysctl.d/90-osprey-security.conf`).
- **Logo:** Original watermark-free vector SVG + PNG sizes (`48`–`512`), wired to `LOGO=osprey` in `/etc/os-release`.

## 2. GitHub Repositories & Latest Commits (`jacksonstewart`)
| Repo | Visibility | Branch / Commit | Purpose |
| --- | --- | --- | --- |
| https://github.com/jacksonstewart/osprey-os | **Private** | `main` @ `bf2fc07e` | `osprey-profile/`, `meta-packages/` (incl. `osprey-dory/PKGBUILD`), logo `assets/`, `scripts/mirror-athena-to-r2.sh`, `README.md`, `.agents/rules/osprey-os.md` |
| https://github.com/jacksonstewart/linux-aegis | Public (fork) | `main` @ `a9530ab5` | Kernel `7.4.0` `PKGBUILD`, `kali-wifi-injection-7.4.patch`, `build-and-publish.yml` (optional GPG/R2, targeting `osprey`), `mirror-athena-to-r2.yml` |
| https://github.com/jacksonstewart/dory | Public (fork) | `main` @ `a31e4142` | Limine + signed UKIs (+ `shim` MOK) fork of `Athena-OS/dory`; preserves all 16 DEs and MIT license |
| https://github.com/jacksonstewart/osprey-os-website | Public | `main` @ `6a1a553d` | GitHub Pages site: https://jacksonstewart.github.io/osprey-os-website/ |
| https://github.com/jacksonstewart/osprey | Public | *(untouched)* | Existing C++/Qt6 ClamAV GUI app |

## 3. Built ISO (Verified Local Build)
- **File:** `out/osprey-os-2026.12.29-x86_64.iso`
- **Size:** `2,206,236,672` bytes (~`2.1 GB` / `2.055 GiB` — ~58 MB over GitHub Releases' 2 GiB cap, so host on Cloudflare R2)
- **SHA-256:** `ca5363f76146c88c5a5ee6d74565b2c6f1727d194bcb30eab42c685bdda03723`
- **Checksum file:** `website/osprey-os-2026.12.29-x86_64.iso.sha256`
- **Hypervisor notes:** Host has `vmware-workstation` installed. Boot in **UEFI mode**, Secure Boot **off** for the Live ISO (unsigned GRUB), 4 GB+ RAM, 2+ vCPUs, 30 GB+ disk.

## 4. Cloudflare R2 (`[osprey]` Pacman Repo & ISO Host)
- **Account ID:** `81c2a054773b9b6bafd83c228d53b1c8`
- **Bucket:** `osprey`
- **S3 Endpoint (`R2_ENDPOINT` — no trailing `/osprey`):** `https://81c2a054773b9b6bafd83c228d53b1c8.r2.cloudflarestorage.com`
- **Public Development URL:** `https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev`
- **Pacman repo URL:** `https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev/$repo/os/$arch`
- **ISO URLs (wired on website):**
  - `https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev/iso/osprey-os-2026.12.29-x86_64.iso`
  - `https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev/iso/osprey-os-2026.12.29-x86_64.iso.sha256`

## 5. Repo Signing Key IDs (Build Host)
- **CachyOS:** `F3B607488DB35A47`
- **Athena OS (`Antonio Voza <vozaanthony@gmail.com>`):** Key ID `A3F78B994C2171D5`, Full Fingerprint `5A34EB551197A065F8A401AFA3F78B994C2171D5` (expires `2027-06-25`)
- **Chaotic-AUR:** `3056513887B78AEB` (plus `chaotic-keyring` / `chaotic-mirrorlist` + `pacman-key --populate chaotic`)

## 6. Key Fixes Applied This Session
1. Used `uefi.grub` (instead of removed `uefi-x64.grub.esp` / `uefi-x64.grub.eltorito`) for `archiso 92-1`.
2. Rebased `kali-wifi-injection.patch` (`net/wireless/chan.c`) → `kali-wifi-injection-7.4.patch` for Linux 7.4's `cfg80211_can_set_monitor_channel(rdev, chandef)`.
3. Fixed `osprey-profile/packages.x86_64`: `dnsutils` → `bind`, removed redundant `bpftool` (in `bpf`).
4. Removed `limine-mkinitcpio-hook` and `limine-snapper-sync` from the **Live ISO** `packages.x86_64` (they aborted `mkinitcpio` looking for `/efi` in the Live ISO chroot). Kept them in `dory`'s `UEFI` list for installed systems.
5. Patched `dory` to install **Limine + signed UKIs (+ `shim` MOK)** on `/efi` instead of `systemd-boot` (zero active `bootctl`/`systemd-boot` calls).
6. Adapted Athena's `uki/rebuild-ukis` → `osprey-profile/airootfs/usr/local/bin/rebuild-ukis` (auto-detects `/efi` vs `/boot`, skips safely on Live ISO when `/etc/kernel/cmdline` is absent, updates Limine v12 `protocol: efi` entries, runs `limine-enroll-config`).
7. Made `linux-aegis` CI workflow (`build-and-publish.yml`) gracefully skip GPG signing and R2 publish when secrets are unset (run `52636152660` succeeded!).

## 7. Remaining Manual Steps
1. **Add GitHub Actions secrets** in `jacksonstewart/linux-aegis` → Settings → Secrets and variables → Actions:
   - `R2_ENDPOINT`, `R2_BUCKET`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`
   - `GPG_PRIVATE_KEY`, `GPG_KEY_ID`, `GPG_PASSPHRASE` *(generate locally with `gpg --full-generate-key`)*
2. **Run** `Actions → Mirror Athena Repo to Osprey R2 → Run workflow` (skips `linux-aegis-*`, `dory-*`, `athena-uki-*` by default) and `Build and Publish` to populate `osprey.db` with `linux-aegis 7.4.0`.
3. **Upload the 2.1 GB ISO** (and `.sha256`) to `s3://osprey/iso/` in Cloudflare R2 so the website download button goes live.
4. **Build & publish `osprey-dory`** (`cd meta-packages/osprey-dory && makepkg -s`) into `[osprey]`.
5. **Switch pacman from `[athena]` to `[osprey]`:** once `curl -I https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev/osprey/os/x86_64/osprey.db` returns `HTTP 200`, uncomment `[osprey]` above `[athena]`, trust your Osprey GPG key, and remove `[athena]` from `osprey-profile/` and `dory/`.
6. **Test the ISO** in VMware Workstation (UEFI, Secure Boot off for Live ISO) and verify `sudo dory` installs cleanly to Limine + signed UKIs.
7. **Later (optional):** Add a scheduled CachyOS kernel auto-bump workflow in `linux-aegis`, package your Qt6 `osprey-app` into `[osprey]`, and add a custom domain for R2 / GitHub Pages.
