# Development readiness review — 30 September 2026

This is a scoped implementation/review record, not a certification, legal
opinion, exhaustive vulnerability audit or permission to install on the owner's PC.
The owner explicitly deferred physical installation and physical USB writes.

## Artifact

`output/kilimanjaro-os-0.1.0-amd64.iso`

SHA-256: `1119dac8c8c290285fa81ef8fd354faedd823f27072611afea2fd443d3f4556f`

The local website download is staged from this artifact. It is a development
ISO with checksums, not a GPG-authenticated public release. No public publishing
or owner release-key creation was performed.

## Changes and findings

- Versioned `kilimanjaro-base` and `kilimanjaro-desktop` packages are now
  installed in the ISO and registered with dpkg. Signed project repository
  snapshot generation and scoped client files are implemented. Actual local
  signed APT installation/upgrade and tamper/expiry rejection passed; see
  [APT integration evidence](APT-TEST-RESULTS.md). Public hosting and the
  owner's trusted archive key remain pending by explicit choice.

- Added canonical GPL-3.0 and scoped original code as GPL-3.0-only. Packaged the
  notices in the OS and website. Upstream authors and file-specific licenses
  remain intact; GPL does not relicense the entire ISO or third-party apps.
- Added explicit Intel/AMD graphics, common Wi-Fi and Intel/SOF audio firmware,
  CPU microcode, Mesa graphics/Vulkan packages and Bluetooth integration.
  Added USB/storage initramfs modules and a read-only hardware report command.
- Fixed stale detached signatures surviving a rebuilt unsigned ISO. Signing
  now requires a full fingerprint, verifies both signatures before publishing
  them, and exports only the public verification key.
- BIOS USB boot failed because the GRUB MBR was passed using an ISOLINUX option.
  Corrected GRUB2 MBR and boot-image patching.
- UEFI USB initially could not find its loader. Added a proper appended GPT EFI
  System Partition instead of marking the EFI image as GPT Basic Data.
  Inspection checks the partition GUID and compares its bytes with the signed
  optical EFI image. Optical and USB boot require separate regression tests.
- ISO inspection now reads the filesystem actually embedded in the ISO rather
  than an unrelated staging tree.

## Evidence and limits

Source validation and six release regression tests passed. The release tests
include real GPG verification and tamper rejection using isolated, disposable
test keys; those keys do not authenticate Gerald or a Kilimanjaro release.

Website browser tests passed 27 tests with one intentional mobile-pointer skip;
the production bundle builds. The ISO's embedded firmware/package baseline,
root ownership, packaged GPL notice and PE signature presence were inspected.
PE signature presence alone does not prove firmware acceptance or ISO authenticity.

Virtual boot checks for this exact artifact passed:

| Virtual media / firmware | Result |
|---|---|
| Optical / BIOS | Graphical target, SDDM and Plasma running |
| USB / BIOS | Graphical target, SDDM and Plasma running |
| Optical / UEFI | Graphical target, SDDM and Plasma running |
| USB / UEFI | Graphical target, SDDM and Plasma running |

Passed logs are under `build/test/optical/`, `build/test/usb/`,
`build/test/uefi-optical/` and `build/test/uefi-usb/`. Static inspection also
passed. These are service-readiness checks, not physical hardware or
installed-system certification. Secure Boot USB was not re-run on this rebuilt
ISO.

The current KVM Secure Boot rerun failed at firmware startup with
`Unsupported image`; preserve that result in `build/test/secureboot-usb/`.
The clean software-emulated run uses `build/test/secureboot-tcg-final/` and
`SMOKE_ACCEL=tcg SMOKE_MEMORY=4096 SMOKE_CPUS=4 SMOKE_TIMEOUT=600`.
An earlier guest-confirmed run ended with a wrapper error after its script was
edited while running; the unchanged-script repeat exited successfully.
A software-emulated pass does not resolve
the KVM failure or qualify physical firmware. Investigate before broader claims.

Previous offline UEFI installation testing used an older artifact and must not
be treated as full installed-system qualification of this rebuilt ISO.

During the initial readiness review, CodeRabbit could not run because the
workspace was not yet a Git repository. Git has since been initialized and
source published; no external automated review of these APT changes is claimed.
Manual inspection and regression
checks do not establish that every issue has been found.

## Open release gates

- Physical live boot, installer destination safety, installed desktop/reboot,
  BIOS installation, encryption/dual boot, update/recovery and hardware matrix.
- NVIDIA driver on actual models, hybrid graphics and ASUS ROG controls. MOK
  enrolment is not a gate: the target deployment runs with Secure Boot disabled,
  so the DKMS-signed modules load unenrolled. Ubuntu 26.04 compatibility is an
  amd64 goal, not a blanket guarantee.
- Trusted-LAN KDE Connect firewall integration: keep UFW enabled; do not open
  discovery/service ports globally just to make pairing work. Review a scoped
  exception against [KDE Connect's documentation](https://userbase.kde.org/KDEConnect).
- Personal release-signing key creation/custody, fingerprint distribution and
  authenticated release publication after testing.
- Artwork/documentation provenance, third-party redistribution/source obligations,
  privacy/legal review and final release claims. Preserve development notices.
- Full translated-interface validation and remaining roadmap acceptance tests.

See [the physical qualification plan](HARDWARE-QUALIFICATION.md). No physical
device has been qualified by virtual-media success.

## Capability corrections

An audit of `output/reports/filesystem.packages` — the package manifest read
back out of the finished ISO — contradicted several claims this document and the
README made. The image shipped without:

- **Discover's APT backend.** `plasma-discover` and `plasma-discover-backend-flatpak`
  were present but `plasma-discover-backend-aptkde` and `packagekit` were not,
  and no Flatpak remote was configured. Discover therefore listed no Debian
  software and no Flatpak software, while the README claimed an APT/PackageKit
  backend.
- **Any printing stack.** No CUPS at all, although the systemd preset was written
  as if CUPS existed. No scanner support either.
- **An English dictionary.** Only `hunspell-sw` was present. With `sw_TZ` as the
  default locale, English documents were spellchecked against a Kiswahili
  dictionary.
- **Firmware updates and hardware diagnostics.** No `fwupd`, `smartmontools`,
  `lm-sensors`, `hdparm`, `nvme-cli` or `ethtool`, so the hardware report could
  not read disk health, temperatures or link state, and there was no in-OS
  remedy for firmware faults.
- **Accessibility, input methods and KWallet.** No Orca, KMag, `espeak-ng`, IBus,
  on-screen keyboard or `kwallet-pam`.
- **A working `nvidia-settings`.** The panel was installed with no driver, and
  the alternatives pointed into an empty `/usr/lib/nvidia/current`.
- **ClamAV that could not work.** Roughly 18 MB of library plus a daemon that
  was disabled, masked, and had no signature database.
- **Guest agents and school file-server clients.** No QEMU/VMware/VirtualBox
  guest integration, no SMB/CIFS, no NFS, no VPN front ends.
- **Archive tools and broad codecs.** No 7-Zip/RAR/unrar, no `libavcodec-extra`.

Separately, `build/rootfs` had drifted **older** than the shipped ISO (an older
kernel and 42 declared packages missing), so `container-repack` and
`container-update` would have produced an image that silently dropped packages.
A committed `__pycache__/*.pyc` was also being copied into the image, and
`make validate` was itself regenerating it during every run.

All of the above are corrected in source: package manifests, the systemd preset,
APT policy, the hardware report, and both `validate.sh` and `iso-static.sh`,
which now assert each promised capability is present and that the deliberately
removed packages stay removed. `tests/validate.sh` runs Python with `-B` so it
stops writing bytecode into the source tree.

These corrections are in the rebuilt ISO identified above.

## Later source corrections — 20 December 2026

A further source audit found defects that the earlier capability pass did not
cover. These are also in the rebuilt ISO:

- Firefox ESR policies lived under `/etc/firefox/policies/`. Debian's
  `firefox-esr` reads `/etc/firefox-esr/policies/` and
  `/usr/lib/firefox-esr/distribution/`. The policies are now installed on those
  paths.
- The network tray autostart used `Exec=kilimanjaro-network-monitor`, but the
  program lived only under `/opt/kilimanjaro/bin`. A `/usr/bin` wrapper now
  puts it on `PATH`.
- `plasma-nano` is the Plasma embedded shell, not an on-screen keyboard. The
  image now ships `onboard`, which works on the default Plasma X11 session.
  `plasma-keyboard` is not in Debian 13 stable.
- Scanning shipped only `sane-utils`. The image now also ships `simple-scan`
  and `sane-airscan`.
- Guest tools claimed VirtualBox support that Debian 13 no longer packages.
  The image now ships QEMU and VMware agents and documents the VirtualBox gap.
- The gaming pillar used the transitional i386 package name `steam`. It now
  uses Debian 13's amd64 `steam-installer` plus `steam-devices`.
- `tests/iso-static.sh` still failed any ISO that contained `nvidia-settings`,
  which contradicted the current gaming pillar.
- The default panel pinned the Calamares launcher. Calamares is removed after
  installation, so the pin is gone; the live menu entry remains and hides
  itself when the installer binary is absent.
- The `wine` metapackage is satisfied by `wine32` alone, so the image now also
  ships `wine64`. Steam recommends 32-bit Vulkan drivers rather than depending
  on them, so the gaming pillar now declares `mesa-vulkan-drivers:i386`,
  `libgl1-mesa-dri:i386` and `libglx-mesa0:i386`.
- The VM launcher and Secure Boot smoke test only looked for older OVMF paths.
  They now also accept the 4 MiB firmware files used by current QEMU packages.
- The live VM defaults to virtio VGA. Hosts whose QEMU build lacks that adapter
  now fall back to standard VGA so the smoke test can start.
- The El Torito EFI image was sized to the signed shim and GRUB with almost no
  free clusters. OVMF then failed optical UEFI boot with
  `Failed to load image \EFI\BOOT\grubx64.efi: Device Error`. The image is now
  at least 16 MiB.
- UEFI optical boot on QEMU's legacy PC IDE DVD often never left firmware.
  The UEFI VM launcher and smoke tests now use Q35 for optical UEFI. USB UEFI
  still uses the PC chipset. The smoke test waits for the serial login prompt
  before attaching, because an early serial client can stall OVMF.
