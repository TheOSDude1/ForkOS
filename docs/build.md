# Come compilare e scaricare la ISO di ForkOS

La ISO si compila **solo in cloud** con GitHub Actions: sul Mac non serve installare niente.

## 1. Primo caricamento del progetto su GitHub (una volta sola)

Git sul Mac è già collegato a `https://github.com/TheOSDude1/ForkOS.git`.
Serve un **token di accesso**, perché GitHub non accetta più la password nel terminale.

1. Apri <https://github.com/settings/personal-access-tokens/new> (token *fine-grained*).
2. **Token name**: `ForkOS Mac` — **Expiration**: 90 giorni.
3. **Repository access** → *Only select repositories* → `TheOSDude1/ForkOS`.
4. **Permissions → Repository permissions**:
   - **Contents**: *Read and write*
   - **Workflows**: *Read and write* (serve per caricare i file in `.github/workflows/`)
5. **Generate token** e copialo (lo vedi una sola volta).
6. Nel Terminale, dentro la cartella del progetto:

   ```bash
   cd ~/Desktop/DEV/ForkOS
   ```

   ```bash
   git push -u origin main
   ```

   - *Username*: `TheOSDude1`
   - *Password*: incolla il **token** (non si vede mentre lo incolli, è normale).

   macOS lo salva nel Portachiavi: le volte successive basta `git push`.

## 2. Avviare la build

1. Vai su <https://github.com/TheOSDude1/ForkOS/actions>.
2. A sinistra scegli **Build ForkOS ISO** → in alto a destra **Run workflow**.
3. *Architettura da compilare*: lascia **`amd64`** (PC x86_64, quella che testi in VMware Workstation)
   → **Run workflow**. `arm64` (Mac/Fusion) e `all` servono solo se un giorno vuoi la versione ARM.
4. La build dura circa **60–120 minuti**. Puoi chiudere la pagina: GitHub ti manda un'email alla fine.

Il workflow **Controlli** parte da solo a ogni push e verifica gli script in meno di un minuto.

## 3. Scaricare la ISO

1. Apri la build terminata (spunta verde) in **Actions**.
2. In fondo alla pagina, sezione **Artifacts**:
   - `ForkOS-amd64` → per VMware Workstation e PC reali
   - (`ForkOS-arm64` compare solo se hai scelto `arm64` o `all`)
3. Scarichi uno **ZIP** (circa 4–5 GB): fai doppio clic per estrarlo. Dentro trovi:
   - `ForkOS-1.0.0-<arch>.iso` — l'immagine
   - `ForkOS-1.0.0-<arch>.iso.sha256` — l'impronta per verificarla
   - `ForkOS-1.0.0-<arch>.manifest` — l'elenco dei pacchetti
4. Verifica che il file non sia corrotto (nella cartella estratta):

   ```bash
   shasum -a 256 -c ForkOS-1.0.0-amd64.iso.sha256
   ```

   Deve stampare `OK`.

   Su **Windows** (PowerShell, nella cartella estratta) confronta questo valore con quello nel file `.sha256`:

   ```powershell
   Get-FileHash .\ForkOS-1.0.0-amd64.iso -Algorithm SHA256
   ```

Gli artifact restano disponibili **14 giorni**.

## 4. Pubblicare una Release (più avanti)

Creare un tag `v1.0.0` avvia la build e pubblica una Release con la ISO divisa in parti
da 1,9 GB (limite GitHub di 2 GiB per file). Le istruzioni per ricomporla sono nella Release.

## Sicurezza della build

- Pacchetti solo dall'archivio ufficiale Ubuntu 26.04: `debootstrap` e `apt` verificano le firme
  con `ubuntu-archive-keyring`.
- Firefox dal Flatpak ufficiale Mozilla su Flathub (flatpak verifica la firma GPG).
- Container di build: immagine ufficiale `ubuntu:26.04`.
- GitHub Actions solo ufficiali (`actions/*`), bloccate al commit SHA.
- Permessi: `contents: read` ovunque; `contents: write` solo per il job che pubblica la Release.
