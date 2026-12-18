#!/usr/bin/env bash
# Gera as capturas de tela reais do jogo com display virtual (Xvfb + Mesa llvmpipe).
#
# Uso:
#   GODOT=/caminho/para/godot tools/capture_screenshots.sh [pasta-de-saida]
#   (padrao: store/screenshots)
#
# Requisitos:
#   - Xvfb e Mesa (libgl1-mesa-dri) acessiveis. Em um desktop/CI com os pacotes
#     instalados (xvfb, libgl1-mesa-dri, libglx-mesa0, libx11-6, libxcursor1,
#     libxinerama1, libxi6, libxrandr2, libxrender1, libxkbcommon0, xkb-data)
#     basta rodar o script. Em conteiner sem root, extraia os .deb num prefixo
#     local e exporte antes: LD_LIBRARY_PATH, LIBGL_DRIVERS_PATH,
#     XKB_CONFIG_ROOT, XKB_BASE_DIR e XVFB=/caminho/Xvfb.
#   - Godot 4.4.1 (variavel GODOT ou comando `godot` no PATH).
#
# Saida:
#   <saida>/*.png          conjunto desktop 1280x720 (15 telas)
#   <saida>/small/*.png    janela menor 960x540 (3 telas)
#   <saida>/mobile/*.png   retrato de celular 720x1280 (7 telas)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT:-godot}"
XVFB="${XVFB:-Xvfb}"
OUT="${1:-$ROOT/store/screenshots}"
TMP="$(mktemp -d)"
PIDS=()

cleanup() {
  for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done
  rm -rf "$TMP"
}
trap cleanup EXIT

start_xvfb() { # display WxH
  local d="$1" geo="$2"
  local xkb="${XKB_CONFIG_ROOT:-/usr/share/X11/xkb}"
  "$XVFB" "$d" -screen 0 "${geo}x24" -ac +extension GLX +extension RANDR +render -noreset \
    -xkbdir "$xkb" >"$TMP/xvfb_${d#:}.log" 2>&1 &
  PIDS+=("$!")
  sleep 2
  if ! kill -0 "$!" 2>/dev/null; then
    echo "Xvfb $d nao iniciou; veja $TMP/xvfb_${d#:}.log" >&2
    cat "$TMP/xvfb_${d#:}.log" >&2
    exit 1
  fi
}

# Checkout limpo (sem .godot/): gera o cache de classes e importa os assets antes.
ensure_import() {
  if [ -f "$ROOT/.godot/global_script_class_cache.cfg" ] && [ -d "$ROOT/.godot/imported" ]; then
    return 0
  fi
  echo "== Importando recursos do projeto (checkout limpo; pode levar ~1 min)..."
  if ! "$GODOT_BIN" --headless --path "$ROOT" --import >"$TMP/import.log" 2>&1; then
    echo "Falha ao importar o projeto; veja $TMP/import.log" >&2
    tail -20 "$TMP/import.log" >&2
    exit 1
  fi
}
ensure_import

export LIBGL_ALWAYS_SOFTWARE=1
export GALLIUM_DRIVER=llvmpipe
start_xvfb :99 1280x720
start_xvfb :98 720x1280

mkdir -p "$OUT/small" "$OUT/mobile" "$TMP/d" "$TMP/s" "$TMP/m"

echo "== desktop 1280x720"
DISPLAY=:99 "$GODOT_BIN" --path "$ROOT" --rendering-driver opengl3 \
  res://tests/screenshot_runner.tscn -- --shots-dir="$TMP/d" >"$TMP/d.log" 2>&1
grep -E "SHOT |SCREENSHOTS DONE|SCRIPT ERROR" "$TMP/d.log" || true
cp "$TMP"/d/*.png "$OUT/"

echo "== janela menor 960x540"
DISPLAY=:99 "$GODOT_BIN" --path "$ROOT" --rendering-driver opengl3 --resolution 960x540 \
  res://tests/screenshot_runner.tscn -- --shots-dir="$TMP/s" --tag=s_ >"$TMP/s.log" 2>&1
for f in 02_char_select 04_gameplay 06_settings; do cp "$TMP/s/s_$f.png" "$OUT/small/$f.png"; done

echo "== retrato 720x1280"
DISPLAY=:98 "$GODOT_BIN" --path "$ROOT" --rendering-driver opengl3 --resolution 720x1280 \
  res://tests/screenshot_runner.tscn -- --shots-dir="$TMP/m" --tag=m_ >"$TMP/m.log" 2>&1
for f in 01_menu 02_char_select 04_gameplay 05_pause 06_settings 08_game_over 09_victory; do
  cp "$TMP/m/m_$f.png" "$OUT/mobile/$f.png"
done

echo "Pronto: $OUT"
