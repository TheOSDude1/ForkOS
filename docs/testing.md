# Checklist di test

## Preparare la VM in VMware Workstation Pro (ISO amd64)

1. **Crea una nuova macchina virtuale** → *Typical* → *Installer disc image file (iso)* → scegli `ForkOS-1.3.0-amd64.iso`.
2. Sistema guest: **Linux → Ubuntu 64-bit**.
3. Disco: **40 GB** o più. Memoria: **8 GB** (minimo 4). Processori: **4 core**.
4. *Customize Hardware* → **Display** → spunta **Accelerate 3D graphics** e imposta 2 GB di memoria grafica.
5. *VM → Settings → Options → Advanced* → **Firmware type: UEFI**, con **Enable secure boot** spuntato.

Per la ISO **arm64** in **VMware Fusion** sul Mac: *File → New* → trascina la ISO →
sistema *Other Linux 6.x kernel 64-bit Arm* → 4 core, 8 GB, 40 GB, **Accelerate 3D Graphics** acceso.

## Fase 3 — sistema base

L'aspetto è ancora quello standard di KDE: la personalizzazione arriva nelle Fasi 4–7.

| # | Cosa provare | Risultato atteso |
|---|---|---|
| 1 | Avvio con **Secure Boot attivo** | Compare il menu "Prova o installa ForkOS 1.3.0" |
| 2 | Prima voce del menu | Arriva al desktop Plasma senza chiedere password (utente `forkos`) |
| 3 | Sessione | *Impostazioni → Informazioni* mostra **Wayland** come piattaforma grafica |
| 4 | Lingua e tastiera | Menu in italiano; digitando `òàùè` in un editor escono le lettere giuste |
| 5 | VMware Tools | La risoluzione si adatta ridimensionando la finestra della VM; copia/incolla Mac↔VM funziona |
| 6 | Rete | Firefox (dal menu delle applicazioni) apre un sito |
| 7 | Audio | Un video su YouTube in Firefox si sente |
| 8 | VLC | Apre e riproduce un file video o audio |
| 9 | Discover | Mostra le app di Flathub |
| 10 | virt-manager | Si apre (in una VM può dare avvisi sulla virtualizzazione annidata: è normale) |
| 11 | Installer | L'icona di installazione sul desktop avvia Calamares in italiano |
| 12 | Installazione | Installa su disco ("Cancella disco"), a fine installazione spegni la VM e in *VM → Settings → CD/DVD* togli la spunta a *Connect at power on*; riaccendi: deve partire il sistema installato (non la sessione live), con Secure Boot attivo. `/var/log/installer/calamares-session.log` deve esistere |
| 13 | Sistema installato | Login con l'utente creato; Snap assente (`snap` nel Terminale dà "comando non trovato") |
| 14 | ARM64 su Fusion | Si avvia fino al desktop Plasma (Wine non è previsto su ARM) |

Il nome che compare nel menu di avvio e nell'installer può ancora essere "Kubuntu" o "Ubuntu":
il branding ForkOS arriva nella Fase 7.

## Fase 4 — aspetto del desktop (questa build)

Va provata su una **nuova installazione** (le impostazioni predefinite valgono per gli utenti nuovi).
Per provarla anche nell'utente già esistente: Konsole → `forkos-style mac` e `forkos-style light`.

| # | Cosa | Risultato atteso |
|---|---|---|
| 1 | Barra del titolo | Titolo centrato; a destra tre cerchi giallo · verde · rosso (chiudi all'estrema destra); al passaggio del mouse compaiono i simboli |
| 2 | Angoli e ombra | Angoli superiori arrotondati, ombra morbida attorno alla finestra |
| 3 | Stile iniziale | Barra in alto (menu, menu dell'app, area notifiche, orologio "gio 10 dic 16:24") e dock flottante centrato in basso |
| 4 | Font e colori | Testo in Inter, accento blu |
| 5 | Icone e cursore | Icone WhiteSur (senza logo Apple), cursore WhiteSur |
| 6 | Effetto genio | Riducendo una finestra a icona si "risucchia" verso la sua icona nel dock |
| 7 | Cambio stile | Menu → "Cambia stile ForkOS": in pochi secondi, senza riavvio, si passa a taskbar con Start centrato; di nuovo e si torna al dock |
| 8 | Chiaro/scuro | Tasto destro su "Cambia stile ForkOS" → Aspetto scuro: colori, barra del titolo e icone diventano scuri; Aspetto chiaro torna indietro |
| 9 | Effetto genio in stile Windows | La finestra si riduce verso la sua icona nella taskbar |

## ForkOS 1.2.6 — desktop modificabile

| # | Cosa | Risultato atteso |
|---|---|---|
| 1 | Tasto destro su un widget → **Modifica widget** | Il desktop si scurisce: i widget si trascinano, il "−" li toglie, la galleria in basso li aggiunge; **Fine** salva, **Esc** annulla |
| 2 | Tasto destro sulla barra o sulla dock → **Modifica barra e dock** | Stessa modalità per elementi della barra e app della dock, senza il pannello di KDE |
| 3 | Menu applicazioni, tasto destro su un'app | Apri, Aggiungi alla dock (o Rimuovi), Crea cartella |
| 4 | Menu applicazioni, trascina un'app su un'altra | Nasce una cartella con nome modificabile; dopo un riavvio c'è ancora |
| 5 | Impostazioni → Barra e Dock | Posizione della dock, cestino, elementi della barra; sotto, la barra di Windows |
| 6 | Impostazioni → Widget | Aggiungi e Rimuovi hanno effetto sul desktop; cambiando città cambia il meteo |
| 7 | Impostazioni → Fork Island | Sfondo, colore delle barre, misure, riquadro libero e ordine cambiano l'isola entro pochi secondi |
| 8 | Menu del tasto destro nelle app | Angoli arrotondati (18 px) |

## ForkOS 1.2.7 — accesso, caricamento, spegnimento, dischi

| # | Cosa | Risultato atteso |
|---|---|---|
| 1 | Accendi il computer | L'accesso ha lo stesso aspetto della schermata di blocco, con Sospendi, Riavvia e Spegni in basso |
| 2 | Cambia sfondo e layout in Impostazioni → Sfondo e stili, poi riavvia | L'accesso usa il nuovo sfondo e il nuovo layout |
| 3 | Inserisci la password | Sfondo sfocato, utente e barra che avanza, poi il desktop; niente logo di avvio |
| 4 | Spegni, poi riaccendi e riavvia | "Spegnimento in corso" e "Riavvio in corso" con la barra che scorre, senza logo |
| 5 | Dolphin → Questo computer | Un'icona per ogni disco aperto, con barra e spazio libero; un clic apre il disco |
| 6 | Collega e apri una chiavetta | Compare in Questo computer in pochi secondi e sparisce quando la espelli |

## ForkOS 1.3.0 — aggiornamenti

Preparazione e pubblicazione: [aggiornamenti.md](aggiornamenti.md).

| # | Cosa | Risultato atteso |
|---|---|---|
| 1 | Impostazioni → Generali → **Aggiornamenti** | Mostra ForkOS 1.3.0 e l'ultimo controllo |
| 2 | PC con la 1.2.9 → installare il file `forkos_1.3.0_all.deb` e riavviare | `fastfetch` dice 1.3.0; documenti, app, sfondo e colori sono quelli di prima |
| 3 | Dopo la pubblicazione di una versione più nuova | Arriva la notifica; accanto a "Generali" c'è il numero 1; la pagina mostra le novità |
| 4 | **Aggiorna** | Chiede la password, mostra la barra, poi "Riavvia ora" |
| 5 | **Ripristina…** → Conferma | Torna la versione di prima, anche senza Internet |
| 6 | Senza Internet → Cerca aggiornamenti | Messaggio chiaro e pulsante Riprova |

## ForkOS 1.2.9 — installer, modalità chiara, trasparenza

Va provata con una **nuova installazione**: i punti 1-4 e 7 riguardano l'installer.

| # | Cosa | Risultato atteso |
|---|---|---|
| 1 | Installer → **Cancella disco** | La nuova partizione si chiama `fork_os` |
| 2 | Installer, aspetto | Tutto scuro, testi leggibili in ogni pagina |
| 3 | Installer, barra finale | La percentuale è sopra la barra, a sinistra, e si legge intera |
| 4 | Menu applicazioni dopo l'installazione | "Installa il sistema" e "Installa ForkOS" non ci sono più |
| 5 | Terminale → `fastfetch` | "Sistema" mostra ForkOS 1.2.9 |
| 6 | Schermata di accesso | Uguale a quella che appare al risveglio dalla sospensione; dopo la password lo sfondo sfocato non cambia fino al desktop |
| 7 | Centro di controllo → chiaro/scuro | Un'unica dissolvenza: barra, finestre e app cambiano insieme |
| 8 | Impostazioni → Aspetto → **Trasparenza delle finestre** | Mentre si trascina cambia solo il numero; al rilascio tutte le finestre aperte, Dolphin compreso, passano insieme al nuovo valore |
| 9 | Dolphin | Barra in alto e colonna a sinistra hanno un colore diverso dalla parte con le cartelle |
| 10 | Finestra a schermo intero | Resta la linea tra la barra con i pulsanti e l'app |
| 11 | Impostazioni in modalità chiara → Schermo → Risoluzione e Disposizione | Riquadri e caselle grigi, ben visibili |
| 12 | Tasto destro in Dolphin e sul desktop | Angoli del menu più rotondi |

## ForkOS 1.2.8 — accesso, chiaro/scuro, timer

| # | Cosa | Risultato atteso |
|---|---|---|
| 1 | Accendi il computer e non toccare nulla | Sfondo nitido, orologio grande e "Premi un tasto o clicca per accedere", come al risveglio dalla sospensione |
| 2 | Premi un tasto o clicca | Lo sfondo si sfoca, l'orologio si rimpicciolisce e compare la password |
| 3 | Cambia sfondo, aspetta 10 secondi ed esci dalla sessione | L'accesso mostra il nuovo sfondo |
| 4 | Cambia layout e orologio in Impostazioni → Sfondo e stili → Lock screen, poi riavvia | L'accesso usa lo stesso layout e lo stesso orologio |
| 5 | Con qualche app aperta passa da scuro a chiaro | Barra, menu e finestre cambiano subito; niente schermo nero, le app restano aperte |
| 6 | Cambia chiaro/scuro 6-7 volte molto in fretta | Il desktop resta al suo posto e alla fine vale l'ultima scelta |
| 7 | Fork Island → 1 min, poi pausa, +1 min, annulla | Il conto alla rovescia parte e i pulsanti rispondono; alla fine notifica e suono |
| 8 | Stile Windows → Start | Il menu si apre al centro dello schermo, staccato dalla barra e con tutti gli angoli arrotondati |
| 9 | Installer, prima pagina | Non c'è più il tasto Dona |

Se l'accesso non segue le scelte: `ls -l /var/lib/forkos/accesso /var/lib/forkos/schermata; systemctl status forkos-accesso.service forkos-accesso.path --no-pager`

## Come riportarmi un errore

1. **Numero del test** e cosa vedi (meglio una **foto o screenshot**).
2. Se la build su GitHub fallisce: apri la build rossa → clicca lo step con la ✗ →
   copia le **ultime 50 righe** del log (o l'URL della pagina, il repository è pubblico).
3. Se il sistema non si avvia: nel menu di avvio scegli **"avvio dettagliato"** e fotografa lo schermo.
4. Se l'avvio arriva fino al desktop ma qualcosa non va: apri **Konsole** e lancia

   ```bash
   journalctl -b -p err --no-pager | tail -n 60
   ```

   poi incollami l'output.
5. Errori dell'installer: **prima di chiudere la finestra di errore e senza riavviare**, in Konsole: `sudo cp /root/.cache/calamares/session.log ~/ 2>/dev/null || cp ~/.cache/calamares/session.log ~/` e allega `~/session.log` alla segnalazione (da Firefox nella VM). Dopo il riavvio della sessione live il log è perso
   (nella sessione live). Incollami le ultime righe.

Puoi anche aprire una segnalazione su GitHub (*Issues → New issue → Segnalazione errore*).
