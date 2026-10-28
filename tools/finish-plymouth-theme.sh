#!/usr/bin/env bash
# Pouziti: tools/finish-plymouth-theme.sh adresar_boot [adresar_shutdown] [#pozadi] [delitel]
#  adresar_boot      PNG snimky startu (razene podle nazvu, prehraji se JEDNOU, posledni snimek zustane)
#  adresar_shutdown  PNG snimky vypnuti (volitelne; '' = bez nich)
#  pozadi            barva pozadi okna (vychozi #202428)
#  delitel           rychlost: 1 snimek na N obnoveni (vychozi 2 = ~25 fps)
set -euo pipefail
BOOT=${1:?pouziti: $0 adresar_boot [adresar_shutdown] [#pozadi] [delitel]}
SHUT=${2:-}; BG=${3:-#202428}; DIV=${4:-2}
OUT="$(cd "$(dirname "$0")/.." && pwd)/plymouth/pivos"

copy_set() {  # $1=adresar $2=prefix ; vypise pocet
  local n=0 f
  while IFS= read -r f; do
    cp "$f" "$OUT/$2-$n.png"; n=$((n+1))
  done < <(find "$1" -maxdepth 1 -name '*.png' | sort -V)
  echo "$n"
}

rm -f "$OUT"/frame-*.png "$OUT"/boot-*.png "$OUT"/shutdown-*.png
NB=$(copy_set "$BOOT" boot)
[[ $NB -gt 0 ]] || { echo "v $BOOT nejsou zadne PNG"; exit 1; }
NS=0
if [[ -n $SHUT ]]; then NS=$(copy_set "$SHUT" shutdown); fi

R=$(printf '%d' "0x${BG:1:2}"); G=$(printf '%d' "0x${BG:3:2}"); B=$(printf '%d' "0x${BG:5:2}")
cat > "$OUT/pivos.script" <<EOS
Window.SetBackgroundTopColor($R / 255, $G / 255, $B / 255);
Window.SetBackgroundBottomColor($R / 255, $G / 255, $B / 255);

boot_n = $NB;
shut_n = $NS;
for (i = 0; i < boot_n; i++)
  boot[i] = Image("boot-" + i + ".png");
for (i = 0; i < shut_n; i++)
  shut[i] = Image("shutdown-" + i + ".png");

sprite = Sprite();
sprite.SetX(Window.GetWidth() / 2 - boot[0].GetWidth() / 2);
sprite.SetY(Window.GetHeight() / 2 - boot[0].GetHeight() / 2);

mode = Plymouth.GetMode();
counter = 0;
fun refresh_callback () {
  idx = Math.Int(counter / $DIV);
  if ((mode == "shutdown" || mode == "reboot") && shut_n > 0) {
    if (idx >= shut_n) idx = shut_n - 1;
    sprite.SetImage(shut[idx]);
  } else {
    if (idx >= boot_n) idx = boot_n - 1;
    sprite.SetImage(boot[idx]);
  }
  counter++;
}
Plymouth.SetRefreshFunction(refresh_callback);
EOS
echo "Hotovo: $NB snimku startu, $NS snimku vypnuti, motiv v $OUT"
