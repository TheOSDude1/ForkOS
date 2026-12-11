# Componenti di terze parti

Componenti grafici liberi che non sono nei repository ufficiali di Ubuntu.
Non sono copiati in questo repository: la build li scarica dal repository
ufficiale dell'autore **a un commit preciso** e si ferma se commit o albero dei
file non corrispondono agli hash qui sotto (`fetch_pinned` in `builder/build.sh`).
Il log della build stampa anche lo SHA-256 dell'archivio dei file.

| Componente | Repository | Commit | Albero (tree) | Licenza | Uso |
|---|---|---|---|---|---|
| WhiteSur icon theme | github.com/vinceliuice/WhiteSur-icon-theme | `73d8040da51a9ed74e47c7366e7e9ff437601a5c` (2026-09-10) | `efe0724af4acffe00184718e68d65f3d53c2802f` | GPL-3.0 | Icone, installate con `install.sh -p` |
| WhiteSur cursors | github.com/vinceliuice/WhiteSur-cursors | `e190baf618ed95ee217d2fd45589bd309b37672b` (2025-04-05) | `283038576426ac9149bdad3b49da9e8068f4ab04` | GPL-3.0 | Cursore (cartella `dist`, nessuno script eseguito) |

**Modifiche:** l'opzione `-p` dell'installer delle icone sostituisce il logo Apple
con quello di KDE: ForkOS non usa marchi di terzi. Le icone del cestino
(`places/scalable/user-trash*.svg`) sono sostituite da quelle di ForkOS
(`branding/icons/`).

Nel sistema i testi delle licenze sono in `/usr/share/doc/forkos-third-party/`.
Questi componenti **non** sono coperti dall'esclusione di `TRADEMARKS.md`.

Per aggiornare un componente: scegliere il nuovo commit, leggere le modifiche,
aggiornare commit e albero qui e in `builder/build.sh`.
