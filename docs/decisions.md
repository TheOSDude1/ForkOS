# Decisioni di progetto

## Fase 1 — base tecnica (confermata il 2026-12-10)

| Tema | Decisione |
|---|---|
| Base | **Ubuntu 26.04 LTS** (archivio ufficiale, firme APT verificate) |
| Desktop | **KDE Plasma 6 su Wayland**, personalizzato con componenti QML propri |
| Installer | **Calamares** (repository Ubuntu) |
| Boot | shim + GRUB + kernel firmati → **Secure Boot** attivo su x86_64 |
| NVIDIA | driver precompilati e firmati dai repository ufficiali Ubuntu |
| Firefox | **Flatpak** ufficiale Mozilla da **Flathub** (firma GPG verificata da flatpak) |
| Bottles | Flatpak da Flathub; Wine dai repository Ubuntu (solo x86_64) |
| Font | **Inter** (SIL OFL 1.1, pacchetto `fonts-inter`) |
| Icone / cursore | **WhiteSur** (GPL-3.0), inclusi in `third-party/` bloccati a commit + SHA-256 |
| Nome "Dynamic Island" | **Fork Island** |
| Sfondi | generati dal progetto (gradienti / onde / paesaggi vettoriali), 5K, chiaro + scuro |
| Repository | pubblico: github.com/TheOSDude1/ForkOS |
| CI | GitHub Actions; runner `ubuntu-24.04` (x86_64) e `ubuntu-24.04-arm` (ARM64) |

## Fase 2 — scelte di design (approvate il 2026-12-10)

Mockup approvato: [`docs/mockups/forkos-design-system.html`](mockups/forkos-design-system.html).
Approvati anche: Fork Island nella barra superiore (Dock) o a destra nella taskbar (Taskbar);
pulsanti title bar giallo · verde · rosso con "chiudi" all'estremità destra; stili chiamati
"Dock" e "Taskbar" nell'interfaccia; i tre concept di sfondo Onde, Alba, Colline.

| Tema | Decisione |
|---|---|
| Accento predefinito | **Blu `#3B82F6`** (tema scuro) / `#2563EB` (tema chiaro) |
| Fork Island | **a destra** (modifica rispetto alla richiesta iniziale "in alto a sinistra") |
| Widget desktop | **colonna a sinistra** |
| Stile al primo avvio | **macOS** (barra superiore + dock) |
| Angoli | **ibridi**: finestre 14 px, card/pannelli 20–28 px, pulsanti a pillola |

### Regole per GitHub Actions

- In cima a ogni workflow: `permissions: contents: read`.
- `contents: write` **solo** nel job che pubblica la Release.
- Solo action ufficiali (`actions/*`) o molto diffuse, **bloccate allo SHA del commit**
  (con la versione in commento).
- Nessuno script scaricato da fonti non verificate; pacchetti solo da archivi
  ufficiali con verifica delle firme.

### Ambiente di test

- Test rapidi x86_64: **VMware Workstation Pro**, host con CPU AMD e grafica integrata.
- Test ARM64: non necessari (deciso il 2026-12-10). La build arm64 resta opzionale, solo su richiesta manuale.
- Test finale: PC reale x86_64.
- `open-vm-tools` + `open-vm-tools-desktop` inclusi nella ISO.

### Loghi ricevuti (SHA-256 degli originali)

```
786bfe61f361edbe8ab67e8b2c87c7b02e945e3a0a1d1658c601d4fcbd641497  forkos-icon.svg
5abc74a90832ab24f7345c203ed7b5977699ce4b7cd43119fc549fdb441f04b1  forkos-icon-dark.svg
f4cf7b5351702d30ce46de55fa67890b57e66dea814453b2477b5d40f6291b37  forkos-logo.svg
7919bb78abce8b181b6e977e68711ec857d547bd836f85536329faf9c8ee58cd  forkos-logo-dark.svg
```

### Limiti noti

- ISO ARM64: niente Wine/Bottles per `.exe` x86, niente Secure Boot, niente NVIDIA.
- Installazione accanto a Windows: BitLocker va **sospeso** prima di installare.
- ISO > 2 GiB: si scarica dagli *Artifacts* del workflow (le Release la pubblicano divisa in parti).
