# ForkOS 1.3.0

A Linux distribution based on **Ubuntu 26.04 LTS** with a heavily customised
**KDE Plasma 6 (Wayland)** desktop: switchable macOS / Windows style, title bars
with round buttons, **Fork Island**, desktop widgets, genie effect, and a
design system that blends Material You and macOS.

> Status: **in development** — version 1.3.0 is being tested. The ISO will be published here when ForkOS is ready.
> What to test and how to report a problem: [`docs/testing.md`](docs/testing.md)

<p align="center">
  <img src="docs/immagini/desktop.webp" width="100%" alt="ForkOS desktop: top bar, widgets on the left and floating dock">
</p>

## Screenshots

### Two styles, one desktop

Switch between a dock and a taskbar in a few seconds, without restarting.

<table>
  <tr>
    <td width="50%"><img src="docs/immagini/stile-windows.webp" alt="Windows style with taskbar"></td>
    <td width="50%"><img src="docs/immagini/centro-di-controllo.webp" alt="Control centre"></td>
  </tr>
  <tr>
    <td align="center"><b>Windows style</b><br>Taskbar with centred icons</td>
    <td align="center"><b>Control centre</b><br>Wi-Fi, dark theme, brightness and volume</td>
  </tr>
</table>

### Fork Island

Live information in the corner of the screen, one click away.

<table>
  <tr>
    <td width="50%"><img src="docs/immagini/fork-island.webp" alt="Fork Island showing processor and memory"></td>
    <td width="50%"><img src="docs/immagini/fork-island-timer.webp" alt="Fork Island with a running timer"></td>
  </tr>
  <tr>
    <td align="center"><b>At a glance</b><br>Processor, memory and temperature</td>
    <td align="center"><b>Timer</b><br>Pause, add a minute or cancel</td>
  </tr>
</table>

### From installation to lock screen

<table>
  <tr>
    <td width="50%"><img src="docs/immagini/installer.webp" alt="ForkOS installer"></td>
    <td width="50%"><img src="docs/immagini/accesso.webp" alt="ForkOS lock screen"></td>
  </tr>
  <tr>
    <td align="center"><b>Installer</b><br>Guided, step by step</td>
    <td align="center"><b>Lock screen</b><br>Same wallpaper, softly blurred</td>
  </tr>
</table>

## What's new in 1.3.0

- Update ForkOS from Settings, without reinstalling
- Go back to the previous version with one click
- Quick search with Windows + Space: apps, files, settings, calculations
- The dock gently magnifies the icons under the pointer
- Menus open and close with a light bounce, and there are more animations in the ForkOS apps
- Only the left sidebar is translucent; the rest of the window is solid

<!-- novita: testo mostrato in Impostazioni > Aggiornamenti
Aggiornamenti di ForkOS dalle Impostazioni, senza reinstallare
Ripristino della versione precedente con un clic
Ricerca veloce con Windows + Spazio: app, file, impostazioni e calcoli
La dock ingrandisce un po' le icone sotto il puntatore
Menu con un lieve rimbalzo e più animazioni nelle app di ForkOS
Trasparente solo la colonna a sinistra, il resto della finestra è pieno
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
