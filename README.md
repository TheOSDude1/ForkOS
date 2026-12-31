# ForkOS 1.3.0

A Linux distribution based on **Ubuntu 26.04 LTS** with a heavily customised
**KDE Plasma 6 (Wayland)** desktop: switchable macOS / Windows style, title bars
with round buttons, **Fork Island**, desktop widgets, genie effect, and a
design system that blends Material You and macOS.

> Status: **in development** — version 1.3.0 is being tested. The ISO will be published here when ForkOS is ready.
> What to test and how to report a problem: [`docs/testing.md`](docs/testing.md)

## What's new in 1.3.0

- Update ForkOS from Settings, without reinstalling
- Go back to the previous version with one click

<!-- novita: testo mostrato in Impostazioni > Aggiornamenti
Aggiornamenti di ForkOS dalle Impostazioni, senza reinstallare
Ripristino della versione precedente con un clic
-->

## Goals

- **x86_64 ISO** (main): real PCs, UEFI with Secure Boot, Intel/AMD/NVIDIA drivers,
  Wi-Fi, Bluetooth, audio, Calamares installer with installation alongside Windows.
- **ARM64 ISO** (testing only): VMware Fusion on Apple Silicon Macs. Same desktop, without Wine.

## Repository layout

| Folder | Contents |
|---|---|
| `builder/` | ISO build scripts, package lists, system configuration files |
| `.github/workflows/` | Cloud builds (GitHub Actions) |
| `branding/` | Original ForkOS logos and wallpapers (**not** GPL, see `TRADEMARKS.md`) |
| `docs/` | Design previews and test checklist |
| `third-party/` | Third-party graphic components with their licences |

## Licence

- Code: **GPL-3.0** (`LICENSE`).
- The names "ForkOS" and "Fork Island", the logos and the original wallpapers are **excluded** from the GPL,
  all rights reserved — see [`TRADEMARKS.md`](TRADEMARKS.md).
