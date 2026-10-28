# PivOS - prvni testovaci ISO (v0.3)

Zaklad: oficialni Arch profil `releng` + labwc (Wayland, nastupce Openboxu).
Zatim bez CachyOS repozitaru a kernelu - nejdriv overit, ze zaklad funguje.
Grafika v live systemu bezi na nouveau (open-source), NVIDIA ovladac pro GTX 1070 se doplni pozdeji.

## Sestaveni (na Archu/CachyOS)
    sudo pacman -S archiso
    sudo ./build.sh        # vysledek: out/pivos-*.iso

## Test (DOPORUCENO nejdriv ve VM, instalator maze disky!)
    qemu-system-x86_64 -enable-kvm -m 2G -bios /usr/share/edk2/x64/OVMF.4m.fd -cdrom out/pivos-*.iso
(UEFI firmware je nutny; cesta k OVMF se muze lisit.)
V live systemu: `sudo pivos-install`. Super+Enter = terminal, Super+D = launcher.

## Kde co upravit
- packages/*.txt  seznamy balicku (base, desktop, dev, gaming, vm, login, x11, plymouth, nvidia, live)
- skel/           konfigurace labwc a profil (jde do live i do nove instalace)
- installer/pivos-install  nastaveni (casova zona, locale, klavesnice) je na zacatku skriptu

## Novinky v0.3 (NEOVERENO - testovat ve VM)
- Login screen: greetd + ReGreet (v cage), vyber session labwc (Wayland) / Openbox (X11 zaloha).
- Napajeci menu: Super+Escape (bin/pivos-power, fuzzel --dmenu; Logout/Reboot/Shutdown).
- Boot screen: plymouth (volitelne v instalatoru, upravuje mkinitcpio HOOKS + quiet splash).
- X11 zaloha: openbox + xorg, holy (bez panelu).
- NVIDIA (Pascal): nvidia-580xx-dkms/utils/settings z AUR pres yay-bin, instalator zapne nvidia-drm.modeset=1. Pro Turing+ je potreba jina vetev (nvidia-open).

## Plymouth animace (pivo)
    tools/make-plymouth-theme.sh start.gif [vypnuti.gif|-] [vyska_px] [#pozadi] [delitel]
Rozseka GIF na snimky v plymouth/pivos/ (frame-N.png start, out-N.png vypnuti) a vygeneruje pivos.script.
Start se prehraje jednou a zustane posledni snimek; vypnuti/restart pouzije out-*. Napis PivOS dat primo do GIFu.
Dokud neexistuje plymouth/pivos/pivos.script, pouzije se vychozi tema plymouthu.
Skript neni otestovany na skutecnem plymouthu - zkusit ve VM.

Hotove snimky (start jednou, volitelne vypnuti):
    tools/finish-plymouth-theme.sh adresar_boot [adresar_shutdown] [#pozadi] [delitel]
(make-plymouth-theme.sh vyse je pro zacyklenou animaci z jednoho GIFu.)

## Kontrola pred instalaci (v0.3)
1. tools/finish-plymouth-theme.sh <boot> [shutdown]   (jinak bude vychozi motiv)
2. sudo ./build.sh  - vypise, kolik snimku motivu nasel; stare ISO v out/ smaze
3. Instalator: opakovani pacstrapu pri vypadku zrcadla, sam uklidi /mnt po neuspesnem pokusu
