# Kilimanjaro Desktop OS implementation roadmap

This roadmap translates the blueprint into testable delivery gates. A phase is complete only when its acceptance checks pass; dates can be assigned after the first full build establishes real effort and hardware constraints.

## Milestone 0 Live image foundation

Status: implementation and initial VM smoke test complete; physical hardware qualification remains.

- reproducible Debian `trixie` amd64 rootfs pipeline
- explicit package manifests
- KDE Plasma 6/Xorg live desktop
- Kilimanjaro `os-release`, locale, timezone, hostname, and service policy
- low-bandwidth APT, NetworkManager, and Firefox defaults
- hybrid BIOS/UEFI GRUB ISO assembly
- checksum and optional GPG signing hooks
- automated offline QEMU boot smoke test
- Plasma 6 desktop, original wallpaper/emblem, global color scheme, SDDM, Plymouth, and GRUB branding
- KDE System Settings, Info Center, and Kilimanjaro creator/product metadata
- Discover APT/Flatpak update paths, Timeshift recovery snapshots, PulseAudio-compatible mixer, and Vulkan diagnostics
- printing and scanning, accessibility tools, on-screen keyboard and input methods
- firmware updates over LVFS, and disk/SMART/sensor/link diagnostics
- SMB/CIFS and NFS clients, VPN front ends, broadband modem support
- Kiswahili and British English spellcheck dictionaries
- Dolphin directory context action to open the selected folder in Konsole

Exit gate status:

- [x] source validation passes
- [x] clean container build completes
- [x] ISO boots in QEMU with 2 GiB RAM
- [x] SDDM starts for the selected `graphical.target`
- [x] visually verify the Plasma X11 desktop in the Secure Boot VM
- [ ] exercise all packaged applications
- [ ] verify Kiswahili UI behavior and English fallback with native speakers
- [ ] capture an idle outbound-network trace confirming the configured APT and connectivity-check policy
- [ ] complete the physical hardware matrix
- [ ] verify Timeshift snapshot creation and restore on a disposable VM install
- [ ] verify PulseAudio-compatible audio controls with virtual and physical audio devices
- [ ] verify Discover lists Debian software, and that a real update installs cleanly
- [ ] verify printing to a physical and a discovered network printer
- [ ] verify scanning through the simple-scan front end
- [ ] verify screen reader, magnifier and on-screen keyboard
- [ ] verify `fwupdmgr get-devices` sees the firmware on a physical machine
- [ ] verify an SMB and an NFS share are reachable from Dolphin
- [ ] qualify the shipped NVIDIA proprietary driver on physical hardware
- [ ] package and validate ASUS ROG Control Center on supported ASUS models before inclusion

## Milestone 1 Installable development image

Status: initial Calamares integration is in the ISO and the live system passes
the automated QEMU boot check; end-to-end installation and first-boot checks
remain open.

- maintain Kilimanjaro Calamares settings and branding as source-controlled overlays
- support BIOS and UEFI installation
- add a safe partitioning test matrix, including encrypted installs
- separate live-session behavior from installed-system behavior
- add installer-specific QEMU tests with disposable virtual disks
- run end-to-end installs to disposable BIOS and UEFI VM disks and reboot from disk
- verify installed branding, desktop, user account, networking, and first boot

## Milestone 1A Kilimanjaro Welcome and software profiles

Status: first functional implementation complete; installation testing remains.

- native Qt welcome experience launched on first Plasma login
- curated Daily, Office, AI/Development, Gaming, Creator, Communication, and Ultimate profiles
- strict root installer that accepts only approved profile/application identifiers
- PolicyKit authentication and visible installation logs
- signed vendor repository flows for Chrome and Cursor
- sandboxed Zoom, Slack, Spotify, Discord, Heroic, and Bottles installation through Flathub
- official-download routing for WPS Office and ChatGPT/Codex
- live-session persistence warning and local hardware summary

Exit gate status:

- [x] source, JSON, Python, shell, and PolicyKit policy validation
- [ ] resolve every optional profile package against Debian `trixie`
- [ ] exercise every profile in a disposable installed VM
- [ ] complete Kiswahili translation
- [ ] add GPU-aware NVIDIA/AMD/Intel driver selection

## Milestone 2 Owned package and update chain

Status: base/desktop package builders, signed static APT snapshot generator and
scoped client configuration implemented. The image can now install the archive
channel, gated on `KILIMANJARO_APT_REPO_URL` in `config/build.env`, and ships
with the channel off because no hosting exists. Disposable APT base-package
install/upgrade, conffile preservation and tamper/expiry rejection tests passed.
Public hosting, owner archive key, rotation, installed-desktop
upgrade/recovery qualification and offline bundles remain pending.
See [APT update implementation](APT-UPDATES.md).

- build `kilimanjaro-base`, `kilimanjaro-desktop`, and archive-keyring packages
- activate the signed static repository on reviewed HTTPS hosting
- define package pinning and Debian security fallback policy
- implement release-key custody, rotation, and revocation procedures
- implement signed offline update bundles

## Milestone 3 User experience and localization

Status: not started.

- refine the implemented Plasma, Plymouth, GRUB, SDDM, wallpaper, and icon design after user testing
- bilingual first-boot GUI for profile, language, content packs, and modem support
- translation catalog and review workflow
- data-usage panel UI with daily and monthly totals
- content-pack manager for Kiwix and Kolibri assets

## Milestone 4 Security and release candidate

Status: not started.

- removable-media mount and scanning design that does not run long work in udev
  (note: ClamAV was removed from the image because it shipped disabled, masked
  and without signature databases; revisit alongside this item)
- decide whether offline update bundles and a content-pack manager are in scope,
  which is what "offline-first" currently promises but does not deliver
- LibreOffice macro policy and document compatibility test corpus
- AppArmor enforcement and exception review
- outbound-network audit with per-process evidence
- Debian-signed Secure Boot chain is implemented and the UEFI live VM reports
  SecureBoot enabled; qualify installed-system boot, physical firmware, and
  third-party kernel-module signing before release
- full physical hardware matrix and pilot deployment
