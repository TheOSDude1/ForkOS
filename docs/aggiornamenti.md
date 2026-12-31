# Aggiornamenti di ForkOS

Tutte le parti di ForkOS (aspetto, app, barra, schermate) stanno in un pacchetto, `forkos`.
La ISO lo contiene già; i PC installati lo aggiornano da **Impostazioni → Generali → Aggiornamenti**.

- Il PC guarda una volta al giorno la Release `aggiornamenti` di questo repository e avvisa. Installa solo quando si preme **Aggiorna**.
- Accetta solo file firmati con la chiave di ForkOS (`builder/rootfs/usr/share/forkos/aggiornamenti/chiave.asc`).
- Prima di installare salva la versione attuale: **Ripristina** la rimette, anche senza rete.
- Ubuntu, KDE e le app si aggiornano a parte, dal Software Center.

## Preparazione (una volta sola)

> La chiave privata e la sua password non vanno mai scritte in chat, in un file del progetto o in una issue.

### 1. Proteggi l'account GitHub
*Settings → Password and authentication → Two-factor authentication*. Conserva i codici di recupero fuori dal computer.

### 2. Crea la chiave
Su un PC con ForkOS, nel Terminale. Il primo comando crea una chiave che dura 5 anni; quando chiede una password lasciala
vuota (la protegge GitHub, e la copia di riserva la proteggi tu al punto 5):

```bash
gpg --quick-gen-key "ForkOS aggiornamenti" ed25519 sign 5y
```

```bash
gpg --armor --export "ForkOS aggiornamenti" > chiave.asc
```

```bash
gpg --armor --export-secret-keys "ForkOS aggiornamenti" > chiave-privata.asc
```

`chiave.asc` è **pubblica**: va nel progetto. `chiave-privata.asc` è **segreta**.

### 3. Crea l'ambiente protetto su GitHub
Nel repository: *Settings → Environments → New environment*, nome `aggiornamenti`.
1. Spunta **Required reviewers**, aggiungi il tuo utente e salva.
2. In *Deployment branches and tags* scegli **Selected branches** e aggiungi `main`.

### 4. Salva la chiave privata
Nella stessa pagina: *Environment secrets → Add environment secret*.
Nome `FORKOS_CHIAVE_FIRMA`, valore: tutto il contenuto di `chiave-privata.asc`, comprese la prima e l'ultima riga.

### 5. Copia di riserva
Metti `chiave-privata.asc` su una chiavetta USB che resta scollegata (meglio dentro un archivio con password), poi cancellalo dal PC.
Senza questa copia, se il segreto di GitHub va perso i PC installati non potranno più ricevere aggiornamenti.

### 6. Aggiungi la chiave pubblica al progetto
Copia `chiave.asc` in `builder/rootfs/usr/share/forkos/aggiornamenti/chiave.asc` e fai il commit.
Finché manca, la pagina Aggiornamenti dice che la funzione non è ancora attiva.

## Pubblicare una versione

1. Aumenta il numero in `VERSION` e scrivi le novità in `novita.txt` (una per riga).
2. Prova la ISO di quella versione.
3. *Actions → Pubblica aggiornamento → Run workflow*, poi **Review deployments → Approve**.

Una versione già pubblicata non si può sostituire: si pubblica un numero più alto.
L'elenco firmato scade dopo un anno: serve almeno una pubblicazione all'anno.

## Passare dalla 1.2.8 o 1.2.9 senza reinstallare

Queste versioni non hanno ancora la funzione. Scarica `forkos_1.3.0_all.deb` dalla Release `aggiornamenti` e, nella cartella dei download:

```bash
sudo apt install ./forkos_1.3.0_all.deb
```

Poi riavvia. Per questo primo passaggio non esiste il pulsante Ripristina, che funziona dagli aggiornamenti successivi.

## Se qualcosa va storto

- Il registro è in `/var/lib/forkos/aggiornamenti/ultimo.log`.
- Se il desktop non parte: `Ctrl+Alt+F3`, accedi, poi `sudo /usr/libexec/forkos/forkos-aggiorna ripristina` e riavvia.
- Se la chiave viene rubata: togli il segreto da GitHub e pubblica una nuova versione solo dopo aver sostituito la chiave.
  I PC installati vanno aggiornati a mano una volta, con il comando qui sopra.
