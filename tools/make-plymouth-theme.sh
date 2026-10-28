#!/usr/bin/env bash
# Pouziti: tools/make-plymouth-theme.sh start.gif [vypnuti.gif] [vyska_px] [pozadi] [delitel]
#  start.gif    animace pri startu (prehraje se jednou, zustane posledni snimek)
#  vypnuti.gif  volitelne: animace pri vypnuti/restartu ("-" = zadna)
#  vyska_px     vyska snimku (vychozi 300)
#  pozadi       barva pozadi, ma sedet s tapetou (vychozi #202428)
#  delitel      rychlost: 1 snimek na N obnoveni (vychozi 2 = ~25 fps)
# Napis "PivOS" musi byt primo v GIFu (text v plymouthu je krehky - chybi fonty v initramfs).
# Spustit na hostiteli (imagemagick: pacman -S imagemagick).
set -euo pipefail
START=${1:?pouziti: $0 start.gif [vypnuti.gif|-] [vyska] [pozadi] [delitel]}
STOP=${2:--}; H=${3:-300}; BG=${4:-#202428}; DIV=${5:-2}
OUT="$(cd "$(dirname "$0")/.." && pwd)/plymouth/pivos"
IM=$(command -v magick || command -v convert) || { echo "chybi imagemagick"; exit 1; }

extract() { # gif prefix -> vypise pocet
  "$IM" "$1" -coalesce -background "$BG" -alpha remove -alpha off \
    -resize "x$H" +repage "$OUT/$2-%d.png"
  ls "$OUT"/$2-*.png | wc -l
}
rm -f "$OUT"/frame-*.png "$OUT"/out-*.png
N=$(extract "$START" frame)
M=0; [[ $STOP != - ]] && M=$(extract "$STOP" out)
[[ $N -gt 0 ]] || { echo "zadne snimky"; exit 1; }

R=$(printf '%d' "0x${BG:1:2}"); G=$(printf '%d' "0x${BG:3:2}"); B=$(printf '%d' "0x${BG:5:2}")
cat > "$OUT/pivos.script" <<EOS
Window.SetBackgroundTopColor($R / 255, $G / 255, $B / 255);
Window.SetBackgroundBottomColor($R / 255, $G / 255, $B / 255);

frame_count = $N;
out_count = $M;
for (i = 0; i < frame_count; i++)
  frame[i] = Image("frame-" + i + ".png");
for (i = 0; i < out_count; i++)
  outf[i] = Image("out-" + i + ".png");

mode = Plymouth.GetMode();
use_out = 0;
if (out_count > 0) {
  if (mode == "shutdown") use_out = 1;
  if (mode == "reboot") use_out = 1;
}

sprite = Sprite();
if (use_out == 1) first = outf[0]; else first = frame[0];
sprite.SetX(Window.GetWidth() / 2 - first.GetWidth() / 2);
sprite.SetY(Window.GetHeight() / 2 - first.GetHeight() / 2);

counter = 0;
fun refresh_callback () {
  idx = Math.Int(counter / $DIV);
  if (use_out == 1) {
    if (idx >= out_count) idx = out_count - 1;
    sprite.SetImage(outf[idx]);
  } else {
    if (idx >= frame_count) idx = frame_count - 1;
    sprite.SetImage(frame[idx]);
  }
  counter++;
}
Plymouth.SetRefreshFunction(refresh_callback);
EOS
echo "Hotovo: start $N snimku, vypnuti $M snimku, motiv v $OUT"
