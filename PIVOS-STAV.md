# PivOS – aktuální stav projektu (v0.3, 27. 10. 2026)

Tento soubor shrnuje celý dosavadní vývoj, aby šlo navázat v novém chatu.
**Má přednost před starším popisem v instrukcích projektu** (ten popisuje v0.1).
Aktuální zdrojáky jsou ve složce `pivos-v0.3/` v tomto projektu
(uživatel má i archiv `pivos-v0.3.tar.gz`).

## Pravidla pro asistenta
- Odpovídej česky, stručně a prakticky.
- Neslibuj, že neotestované věci fungují; vždy řekni, co je ověřené.
- Kód mazající disky jen s potvrzením a s doporučením testu ve VM.
- Vycházej z výpisů/screenshotů uživatele.
- Názvy balíčků ověřuj (archlinux.org/packages, AUR). Psaní z hlavy už
  způsobilo chybu (`pcmanfm-gtk3` neexistuje, správně `pcmanfm`).

## Uživatel a cíl
- Vývojář a hráč, Arch/CachyOS hostitel, GPU NVIDIA GTX 1070 (Pascal).
- Cíl: minimalistický systém, který jde kdykoli přeinstalovat a mít vše
  nastavené. Priorita č. 1 je nízká spotřeba RAM.
- Wayland (labwc, plovoucí okna jako Windows) + X11 záloha (Openbox).
  Nechce Hyprland ani dlaždicové WM.
- Klávesnice US. Locale en_US + cs_CZ, zóna Europe/Prague.
- Pomalý internet → důležitá cache balíčků při reinstalaci.
- Testuje ve virt-manageru (QEMU/KVM, UEFI/OVMF, 2 GB RAM).
  Ve VM má druhý disk `/dev/vdb` jako /home s cache.
- Plánuje test na reálném HW (volný disk, PC s GTX 1070).

## Struktura projektu v0.3
```
build.sh                       sestaví ISO (sudo, na hostiteli)
installer/pivos-install        instalátor (jen UEFI)
bin/pivos-power                napájecí menu (fuzzel --dmenu), Super+Escape
packages/base.txt              vždy: base linux linux-firmware networkmanager sudo nano git btop firefox pcmanfm gvfs udisks2
packages/desktop.txt           vždy: labwc waybar fuzzel foot swaybg xorg-xwayland pipewire(+pulse) wireplumber ttf-dejavu
packages/x11.txt               vždy: xorg-server xorg-xinit openbox xterm xorg-xsetroot xorg-setxkbmap
packages/dev.txt               volitelně: base-devel neovim docker distrobox code (Code - OSS)
packages/gaming.txt            volitelně: steam gamemode mangohud (zapne multilib)
packages/vm.txt                volitelně: qemu-desktop libvirt virt-manager dnsmasq edk2-ovmf swtpm
packages/login.txt             volitelně (výchozí ano): greetd greetd-regreet cage
packages/plymouth.txt          volitelně: plymouth
packages/nvidia.txt            volitelně: base-devel dkms linux-headers git (ovladač jde z AUR)
packages/live.txt              jen ISO: sudo gptfdisk parted dosfstools e2fsprogs arch-install-scripts
skel/.bash_profile             bez login screenu: na tty1 spustí labwc
skel/.config/labwc/{autostart,rc.xml,environment}   tapeta, waybar, Super+D fuzzel, Super+Escape power menu, XKB us
skel/.config/openbox/autostart setxkbmap us, xsetroot
plymouth/pivos/pivos.plymouth  kostra motivu (ModuleName=script)
tools/finish-plymouth-theme.sh hotové PNG snímky -> motiv (start 1x, volitelně vypnutí)
tools/make-plymouth-theme.sh   GIF -> zacyklená animace (alternativa)
```

## build.sh
- Základ je archiso profil `releng`, přidá desktop.txt + live.txt, odstraní modemmanager.
- Kopíruje packages/, skel/, bin/, plymouth/ do ISO (`/usr/share/pivos/…`).
- Live uživatel `live` s autologinem na tty1 a NOPASSWD sudo.
- Zkontroluje motiv plymouthu (vypíše počet snímků nebo varování), smaže staré ISO v out/.

## Instalátor (pivos-install)
- UEFI + systemd-boot, ext4, kernel na ESP (/boot), detekce ucode.
- Režim 1: celý disk (opsání názvu disku). Režim 2: existující oddíly,
  formátuje jen root, ESP volitelně, home nikdy.
- Úklid /mnt po neúspěšném pokusu (zabije gpg-agent/dirmngr, odpojí,
  jinak vypíše blokující procesy); v režimu 2 kontrola, že oddíly nejsou
  připojené a root ≠ ESP/home.
- Cache: když je zadán home oddíl, `/home/.pivos-pkgcache` se bind-mountne
  na `/var/cache/pacman/pkg` (řádek se pak smaže z fstab). Přežije reinstalaci
  v režimu 2. AUR zdroje (yay) se necachují.
- pacstrap s deduplikací balíčků a nabídkou opakování (výpadky zrcadel).
- Uživatel ve wheel/video/audio/input, root zamčený. Zapíná NetworkManager,
  systemd-timesyncd, fstrim.timer; s VM libvirtd + skupina libvirt.
- greetd: `/etc/greetd/config.toml`, vt=1, `cage -s -- regreet`, uživatel greeter.
- Plymouth: zkopíruje motiv (jen pokud je v ISO `pivos.script`), nastaví ho,
  přidá hook `plymouth` za `systemd` (nový Arch má systemd HOOKS) nebo za `udev`,
  `mkinitcpio -P`, do boot položky `quiet splash`.
- NVIDIA (výchozí ano jen když lspci najde NVIDIA): postaví yay-bin v chrootu
  (dočasné NOPASSWD sudo), `yay -S nvidia-580xx-dkms nvidia-580xx-utils
  nvidia-580xx-settings` (+ lib32 při gaming), boot parametr `nvidia-drm.modeset=1`.
  Pascal NEFUNGUJE s nvidia-open; 580xx je legacy větev. CachyOS má tyto
  balíčky v repu – po přidání CachyOS rep nahradit AUR/yay.
- Docker: v dev.txt, ale služba ani skupina se nezapínají (nedořešeno).

## Co je otestované (ve VM)
- Build ISO, live systém, labwc: live ~408 MB used.
- Instalace v režimu 1 i 2, login přes ReGreet, přepínání labwc/Openbox
  (session typ ověřen `echo $XDG_SESSION_TYPE`).
- Nainstalovaný systém v labwc: ~465 MB used po přihlášení. Firefox + Code
  přidají ~0,9 GB (Code/Electron je největší položka; zvážit přesun do volitelné vrstvy).
- Super+Escape menu funguje v labwc (v Openboxu ne – výchozí menu Openboxu
  odkazuje na neexistující programy, zatím neřešeno).
- Plymouth s výchozím motivem: po ruční opravě HOOKS funguje.

## Neověřené / otevřené
- Motiv s pivem: uživatel má hotové PNG snímky (start: půllitr přijede
  zleva a naplní se; vypnutí: vyprázdní se a odjede doprava; nápis „PivOS“
  pod ním – musí být přímo ve snímcích). Skript `finish-plymouth-theme.sh`
  generuje `pivos.script`, ale v plymouthu NEBYL spuštěn. V minulé instalaci
  motiv chyběl, protože ISO bylo postaveno bez `pivos.script`.
  Ruční doinstalace: zkopírovat `plymouth/pivos` do
  `/usr/share/plymouth/themes/pivos` a `sudo plymouth-set-default-theme -R pivos`.
- Uživatel omylem napsal do HOOKS `sustemd` (ručně), opraveno.
- labwc „Reconfigure“ v menu prý nefunguje – nedořešeno (čeká se na výpis
  `labwc --reconfigure` a journalctl).
- Sdílená schránka ve VM: spice-vdagent funguje jen v X11, ve Waylandu ne.
- fuzzel ukazuje xgps/qv4l2 (závislosti waybaru a ffmpeg) – kosmetika,
  případně skrýt NoDisplay=true přes skel.
- Pohyb oken ve VM zatěžuje CPU (software rendering); doporučeno Virtio + OpenGL.
- Reálný HW: Secure Boot vypnout, NVIDIA 580xx + labwc/ReGreet na Pascalu
  neověřeno (X11 záloha existuje).
- Při režimu 2 s existujícím home se nový skel nekopíruje.

## Další kroky
1. Reinstalace ve VM z nového ISO s motivem piva; ověřit boot i shutdown animaci.
2. Test na reálném HW (GTX 1070, NVIDIA 580xx).
3. v0.4: CachyOS repozitáře + klíč, kernel `linux-cachyos`, NVIDIA z jejich repa
   (odpadne yay/AUR), případně cachyos-settings.
4. Docker (služba + skupina), menu Openboxu, volitelně Code jako vrstva,
   applet hlasitosti/Wi-Fi do waybaru.
5. Později vlastní launcher/panely jako PKGBUILD + vlastní repozitář,
   BIOS, šifrování, branding (ne značku CachyOS).
