# ForkOS 1.0.0

Distribuzione Linux basata su **Ubuntu 26.04 LTS** con **KDE Plasma 6 (Wayland)**
pesantemente personalizzato: stile intercambiabile macOS / Windows, title bar
con pulsanti a cerchietto, **Fork Island**, widget desktop, effetto lampada,
design system che unisce Material You e macOS.

> Stato: **Fase 4** — aspetto del desktop: tema ForkOS, stile macOS/Windows con cambio istantaneo (`forkos-style`), effetto genio, icone e cursore WhiteSur.
> Come compilare: [`docs/build.md`](docs/build.md) · Come testare: [`docs/testing.md`](docs/testing.md)

## Obiettivi

- **ISO x86_64** (principale): PC reali, UEFI con Secure Boot, driver Intel/AMD/NVIDIA,
  Wi-Fi, Bluetooth, audio, installer Calamares con installazione accanto a Windows.
- **ISO ARM64** (solo test): VMware Fusion su Mac Apple Silicon. Stesso desktop, senza Wine.

## Struttura del repository

| Cartella | Contenuto |
|---|---|
| `builder/` | Script di build della ISO, elenchi pacchetti, file di configurazione del sistema |
| `.github/workflows/` | Build in cloud (GitHub Actions) |
| `branding/` | Loghi e sfondi originali ForkOS (**non** GPL, vedi `TRADEMARKS.md`) |
| `docs/` | Decisioni di progetto, guide di build, installazione e aggiornamento |
| `third-party/` | Componenti grafici di terze parti con le loro licenze |

## Licenza

- Codice: **GPL-3.0** (`LICENSE`).
- Nome "ForkOS", "Fork Island", loghi e sfondi originali: **esclusi** dalla GPL,
  tutti i diritti riservati — vedi [`TRADEMARKS.md`](TRADEMARKS.md).
