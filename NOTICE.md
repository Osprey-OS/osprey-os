# Third-Party Notices — Osprey OS

Osprey OS's original profile configurations, meta-packages, scripts, and original
vector logo (`assets/osprey-logo.svg` / `.png`) are licensed under the MIT
License (see [LICENSE](LICENSE)).

This repository also incorporates or references the following open-source works,
all of which retain their original copyright notices and licenses:

- **Athena OS `uki/rebuild-ukis`** (`osprey-profile/airootfs/usr/local/bin/rebuild-ukis`)
  - License: MIT License — `Copyright (c) 2026 Athena OS`
  - Modifications (2026-12-29): output UKIs to `<ESP>/EFI/Osprey/`, auto-detect
    `/efi` vs `/boot`, include both Intel and AMD microcode images when present,
    skip cleanly inside Live ISO build chroots when `/etc/kernel/cmdline` is
    absent, sync Limine v12 `protocol: efi` entries, and invoke
    `limine-enroll-config` when enabled.
- **Athena OS** — desktop environment configs and base repository packages
  (MIT / GPLv3, per respective upstream packages).
- **CachyOS** — `x86-64-v3` optimized repositories, BORE kernel base, and
  `limine-mkinitcpio-hook` / `limine-snapper-sync`.
- **Arch Linux & `archiso`** — Live ISO tooling and base packages.
- **BlackArch Linux** — security tool repository.
- **Limine** — installed-system UEFI bootloader (BSD-2-Clause).
- **Osprey OS `dory` fork** (`meta-packages/osprey-dory`) — MIT License,
  `Copyright (c) 2025 Kyler Clay`, modifications `Copyright (c) 2026 Jack Stevens (Osprey OS)`.

Each package installed into the Live ISO or target system remains governed by
its own upstream license.
