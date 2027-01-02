# Test checklist

ForkOS menus are in Italian: menu names are shown here as they appear on screen.

## Setting up the VM in VMware Workstation Pro (amd64 ISO)

1. **Create a New Virtual Machine** → *Typical* → *Installer disc image file (iso)* → choose `ForkOS-1.3.0-amd64.iso`.
2. Guest system: **Linux → Ubuntu 64-bit**.
3. Disk: **40 GB** or more. Memory: **8 GB** (minimum 4). Processors: **4 cores**.
4. *Customize Hardware* → **Display** → tick **Accelerate 3D graphics** and set 2 GB of graphics memory.
5. *VM → Settings → Options → Advanced* → **Firmware type: UEFI**, with **Enable secure boot** ticked.

For the **arm64** ISO in **VMware Fusion** on a Mac: *File → New* → drag in the ISO →
system *Other Linux 6.x kernel 64-bit Arm* → 4 cores, 8 GB, 40 GB, **Accelerate 3D Graphics** on.

## Phase 3 — base system

At this stage the look is still standard KDE: customisation arrives in Phases 4–7.

| # | What to try | Expected result |
|---|---|---|
| 1 | Boot with **Secure Boot on** | The "Prova o installa ForkOS 1.3.0" menu appears |
| 2 | First menu entry | Reaches the Plasma desktop without asking for a password (user `forkos`) |
| 3 | Session | *Impostazioni → Informazioni* shows **Wayland** as the graphics platform |
| 4 | Language and keyboard | Menus in Italian; typing `òàùè` in an editor produces the right letters |
| 5 | VMware Tools | The resolution adapts when the VM window is resized; copy/paste between host and VM works |
| 6 | Network | Firefox (from the application menu) opens a website |
| 7 | Audio | A YouTube video in Firefox can be heard |
| 8 | VLC | Opens and plays a video or audio file |
| 9 | Discover | Shows the Flathub apps |
| 10 | virt-manager | Opens (in a VM it may warn about nested virtualisation: this is normal) |
| 11 | Installer | The install icon on the desktop starts Calamares in Italian |
| 12 | Installation | Install to disk ("Cancella disco"), then shut down the VM and in *VM → Settings → CD/DVD* untick *Connect at power on*; power it on again: the installed system must start (not the live session), with Secure Boot on. `/var/log/installer/calamares-session.log` must exist |
| 13 | Installed system | Login with the user you created; Snap is absent (`snap` in the terminal says "command not found") |
| 14 | ARM64 on Fusion | Boots to the Plasma desktop (Wine is not planned on ARM) |

The name shown in the boot menu and in the installer may still be "Kubuntu" or "Ubuntu":
ForkOS branding arrives in Phase 7.

## Phase 4 — desktop look

Test on a **fresh installation** (the defaults apply to new users).
To try it with an existing user too: Konsole → `forkos-style mac` and `forkos-style light`.

| # | What | Expected result |
|---|---|---|
| 1 | Title bar | Centred title; three circles on the right, yellow · green · red (close at the far right); symbols appear on mouse hover |
| 2 | Corners and shadow | Rounded top corners, soft shadow around the window |
| 3 | Initial style | Top bar (menu, app menu, notification area, clock "gio 10 dic 16:24") and a floating dock centred at the bottom |
| 4 | Font and colours | Text in Inter, blue accent |
| 5 | Icons and cursor | WhiteSur icons (without the Apple logo), WhiteSur cursor |
| 6 | Genie effect | A minimised window is "sucked" towards its icon in the dock |
| 7 | Style switch | Menu → "Cambia stile ForkOS": within a few seconds, without restarting, it switches to a taskbar with centred Start; do it again to return to the dock |
| 8 | Light/dark | Right-click "Cambia stile ForkOS" → Aspetto scuro: colours, title bar and icons turn dark; Aspetto chiaro switches back |
| 9 | Genie effect in Windows style | The window shrinks towards its icon in the taskbar |

## ForkOS 1.2.6 — editable desktop

| # | What | Expected result |
|---|---|---|
| 1 | Right-click a widget → **Modifica widget** | The desktop dims: widgets can be dragged, "−" removes them, the gallery at the bottom adds them; **Fine** saves, **Esc** cancels |
| 2 | Right-click the bar or the dock → **Modifica barra e dock** | Same mode for bar items and dock apps, without the KDE panel |
| 3 | Application menu, right-click an app | Open, Add to dock (or Remove), Create folder |
| 4 | Application menu, drag one app onto another | A folder with an editable name is created; it is still there after a restart |
| 5 | Impostazioni → Barra e Dock | Dock position, trash, bar items; below, the Windows-style bar |
| 6 | Impostazioni → Widget | Add and Remove take effect on the desktop; changing city changes the weather |
| 7 | Impostazioni → Fork Island | Background, bar colour, sizes, free slot and order change the island within a few seconds |
| 8 | Right-click menu in apps | Rounded corners (18 px) |

## ForkOS 1.2.7 — login, loading, shutdown, disks

| # | What | Expected result |
|---|---|---|
| 1 | Turn on the computer | The login screen looks like the lock screen, with Suspend, Restart and Shut down at the bottom |
| 2 | Change wallpaper and layout in Impostazioni → Sfondo e stili, then restart | The login screen uses the new wallpaper and layout |
| 3 | Enter the password | Blurred wallpaper, user and a moving progress bar, then the desktop; no boot logo |
| 4 | Shut down, then turn on again and restart | "Spegnimento in corso" and "Riavvio in corso" with the moving bar, without a logo |
| 5 | Dolphin → Questo computer | One icon for each mounted disk, with a bar and free space; one click opens the disk |
| 6 | Plug in and open a USB stick | It appears in Questo computer within a few seconds and disappears when ejected |

## ForkOS 1.3.0 — search, dock, animations, transparency

| # | What | Expected result |
|---|---|---|
| 1 | File, Note, Impostazioni | Only the left sidebar is translucent, with the blurred background; title bar and content are solid |
| 2 | Move the pointer over the dock | Nearby icons grow slightly and shrink back when the pointer leaves; clicking, right-clicking and dragging icons work as before |
| 3 | Right-click on the desktop | The menu opens and closes with a light bounce |
| 4 | **Windows + Space** | The quick search opens, ready to type; the same keys, Esc or a click outside close it |
| 5 | Quick search: `fire`, `schermo`, a file name, `12*7,5` | App, settings page, file, result 90 (Enter copies it) |
| 6 | Impostazioni → click the search box, then click elsewhere or press Esc | The blue outline disappears and typing no longer goes there |
| 7 | ForkOS logo in the top bar | The menu is detached from the bar and from the left edge |
| 8 | Date in the top bar | In Italian, e.g. "gio 31 dic" |

## ForkOS 1.3.0 — updates

| # | What | Expected result |
|---|---|---|
| 1 | Impostazioni → Generali → **Aggiornamenti** | Shows ForkOS 1.3.0 and the last check |
| 2 | PC with 1.2.9 → install the `forkos_1.3.0_all.deb` file and restart | `fastfetch` says 1.3.0; documents, apps, wallpaper and colours are the same as before |
| 3 | After a newer version is published | A notification arrives; a number 1 appears next to "Generali"; the page shows what's new |
| 4 | **Aggiorna** | Asks for the password, shows the progress bar, then "Riavvia ora" |
| 5 | **Ripristina…** → Conferma | The previous version comes back, even without Internet |
| 6 | Without Internet → Cerca aggiornamenti | Clear message and a Riprova button |

## ForkOS 1.2.9 — installer, light mode, transparency

Test with a **fresh installation**: items 1-4 and 7 concern the installer.

| # | What | Expected result |
|---|---|---|
| 1 | Installer → **Cancella disco** | The new partition is named `fork_os` |
| 2 | Installer, look | Fully dark, readable text on every page |
| 3 | Installer, final bar | The percentage is above the bar, on the left, and fully readable |
| 4 | Application menu after installation | "Installa il sistema" and "Installa ForkOS" are gone |
| 5 | Terminal → `fastfetch` | "Sistema" shows ForkOS 1.2.9 |
| 6 | Login screen | Same as the one shown when waking from sleep; after the password the blurred wallpaper does not change until the desktop appears |
| 7 | Control centre → light/dark | A single cross-fade: bar, windows and apps change together |
| 8 | Impostazioni → Aspetto → **Trasparenza delle finestre** | Only the number changes while dragging; on release all open windows, Dolphin included, move to the new value together |
| 9 | Dolphin | The top bar and left column have a different colour from the folder area |
| 10 | Maximised window | The line between the button bar and the app is still there |
| 11 | Impostazioni in light mode → Schermo → Risoluzione and Disposizione | Grey panels and boxes, clearly visible |
| 12 | Right-click in Dolphin and on the desktop | Rounder menu corners |

## ForkOS 1.2.8 — login, light/dark, timer

| # | What | Expected result |
|---|---|---|
| 1 | Turn on the computer and touch nothing | Sharp wallpaper, large clock and "Premi un tasto o clicca per accedere", as when waking from sleep |
| 2 | Press a key or click | The wallpaper blurs, the clock shrinks and the password field appears |
| 3 | Change wallpaper, wait 10 seconds and log out | The login screen shows the new wallpaper |
| 4 | Change layout and clock in Impostazioni → Sfondo e stili → Lock screen, then restart | The login screen uses the same layout and clock |
| 5 | With a few apps open, switch from dark to light | Bar, menus and windows change at once; no black screen, apps stay open |
| 6 | Switch light/dark 6-7 times very quickly | The desktop stays in place and the last choice wins |
| 7 | Fork Island → 1 min, then pause, +1 min, cancel | The countdown starts and the buttons respond; at the end there is a notification and a sound |
| 8 | Windows style → Start | The menu opens in the centre of the screen, detached from the bar and with all corners rounded |
| 9 | Installer, first page | The Donate button is gone |

If the login screen does not follow your choices: `ls -l /var/lib/forkos/accesso /var/lib/forkos/schermata; systemctl status forkos-accesso.service forkos-accesso.path --no-pager`

## How to report a problem

1. **Test number** and what you see (a **photo or screenshot** is best).
2. If the system does not boot: choose **"avvio dettagliato"** in the boot menu and take a photo of the screen.
3. If it reaches the desktop but something is wrong: open **Konsole** and run

   ```bash
   journalctl -b -p err --no-pager | tail -n 60
   ```

   then paste the output.
4. Installer errors: **before closing the error window and without restarting**, in Konsole:
   `sudo cp /root/.cache/calamares/session.log ~/ 2>/dev/null || cp ~/.cache/calamares/session.log ~/`
   and attach `~/session.log`. Once the live session restarts, the log is lost.

> **Reports on GitHub are public.** Logs and photos may contain your username, computer name or Wi-Fi network name:
> remove them before posting. Never include passwords, codes or keys.

You can also open a report on GitHub (*Issues → New issue → Segnalazione errore*).
