#!/usr/bin/env bash
# Mede FPS e memoria com o jogo rodando de verdade (Xvfb + Mesa llvmpipe).
#
# Uso:
#   tools/measure_perf.sh [--seconds=12]
#
# Roda tests/perf_runner.tscn: partida real (jogador nivel 12 no patio do
# castelo, chefe + 12 inimigos, movimento e habilidades) por N segundos,
# descarta 2 s de aquecimento e imprime a linha PERF RESULT com FPS medio/min/
# 1% baixo/max, memoria estatica e pico do Godot, RSS e pico do processo.
#
# Requisitos: Xvfb e Mesa (libgl1-mesa-dri) acessiveis e Godot 4.4.1.
# Em ambiente sem root, extraia os .deb num prefixo local e exporte antes:
#   LD_LIBRARY_PATH, LIBGL_DRIVERS_PATH, XKB_CONFIG_ROOT, XKB_BASE_DIR e XVFB=/caminho/Xvfb
# Variavel GODOT aponta para o binario do Godot (padrao: `godot` no PATH).

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT:-godot}"
XVFB="${XVFB:-Xvfb}"
SCENE="res://tests/perf_runner.tscn"
TMP="$(mktemp -d)"
PIDS=()
ARGS=("$@")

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
    echo "Xvfb $d nao iniciou:" >&2
    grep -vE "Could not resolve keysym|^>" "$TMP/xvfb_${d#:}.log" >&2 || true
    exit 1
  fi
}

ensure_import() {
  if [ -f "$ROOT/.godot/global_script_class_cache.cfg" ] && [ -d "$ROOT/.godot/imported" ]; then
    return 0
  fi
  echo "== Importando recursos do projeto (checkout limpo; pode levar ~1 min)..."
  if ! "$GODOT_BIN" --headless --path "$ROOT" --import >"$TMP/import.log" 2>&1; then
    echo "Falha ao importar o projeto:" >&2
    tail -20 "$TMP/import.log" >&2
    exit 1
  fi
}
ensure_import

export LIBGL_ALWAYS_SOFTWARE=1
export GALLIUM_DRIVER=llvmpipe
start_xvfb :99 1280x720

LOG="$TMP/perf.log"
DISPLAY=:99 timeout 280 "$GODOT_BIN" --path "$ROOT" --rendering-driver opengl3 \
  "$SCENE" -- "${ARGS[@]}" >"$LOG" 2>&1
CODE=$?
grep -E "^PERF " "$LOG" || true
if [ "$CODE" -ne 0 ] || ! grep -q "^PERF OK" "$LOG"; then
  echo "Medicao de performance FALHOU (exit $CODE)" >&2
  grep -E "SCRIPT ERROR|ERROR" "$LOG" | head -20 >&2 || true
  exit 1
fi
exit 0
