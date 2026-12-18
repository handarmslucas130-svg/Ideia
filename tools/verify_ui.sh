#!/usr/bin/env bash
# Verificacao automatica de layout da UI (roda o jogo de verdade sob Xvfb + Mesa llvmpipe).
#
# Uso:
#   tools/verify_ui.sh              # 1280x720 e 720x1280, em PT e EN; falha se houver violacao
#   tools/verify_ui.sh --self-test  # prova que a verificacao falha quando uma violacao e injetada
#
# O que ele checa em cada tela (ver tests/ui_verify_runner.gd):
#   (a) imagem em branco/uniforme e textos esperados ausentes;
#   (b) Control visual fora do viewport, fora da area segura (4 px) ou fora do container;
#   (c) texto cortado/truncado/maior que o recipiente (medido com a fonte real);
#   (d) sobreposicao entre dois controles com texto visivel.
#
# Requisitos: Xvfb e Mesa (libgl1-mesa-dri) acessiveis e Godot 4.4.1.
# Em ambiente sem root, extraia os .deb num prefixo local e exporte antes:
#   LD_LIBRARY_PATH, LIBGL_DRIVERS_PATH, XKB_CONFIG_ROOT, XKB_BASE_DIR e XVFB=/caminho/Xvfb
# (o mesmo esquema usado por tools/capture_screenshots.sh).
# Variavel GODOT aponta para o binario do Godot (padrao: `godot` no PATH).

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT:-godot}"
XVFB="${XVFB:-Xvfb}"
SCENE="res://tests/ui_verify_runner.tscn"
TMP="$(mktemp -d)"
PIDS=()

cleanup() {
  for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done
  rm -rf "$TMP"
}
trap cleanup EXIT

MODE="verify"
while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) MODE="self-test" ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "Argumento invalido: $1" >&2; exit 2 ;;
  esac
  shift
done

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

# Em um checkout limpo o Godot ainda nao tem o cache de classes (class_name) nem os
# assets importados; sem isso os scripts falham ao carregar. Gera o cache uma vez.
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
start_xvfb :98 720x1280

# run_case <display> <resolucao> <lang> <log> [args extras...]
run_case() {
  local disp="$1" res="$2" lang="$3" log="$4"
  shift 4
  DISPLAY="$disp" timeout 280 "$GODOT_BIN" --path "$ROOT" --rendering-driver opengl3 \
    --resolution "$res" "$SCENE" -- --lang="$lang" "$@" >"$log" 2>&1
}

if [ "$MODE" = "self-test" ]; then
  echo "== Auto-teste: injetando violacoes conhecidas (a verificacao DEVE falhar)"
  FAIL=0
  for spec in "overflow:FORA DO VIEWPORT" "truncate:TEXTO MAIOR QUE O RECIPIENTE" "overlap:SOBREPOSICAO DE TEXTO" "blank:TELA EM BRANCO"; do
    kind="${spec%%:*}"
    token="${spec#*:}"
    log="$TMP/inject_${kind}.log"
    run_case ":99" "1280x720" "pt" "$log" --inject="$kind"
    code=$?
    first="$(grep -m1 '^VIOLATION' "$log" || true)"
    if [ "$code" -ne 0 ] && grep -q "$token" "$log"; then
      echo "[self-test] inject=$kind -> FALHOU como esperado (exit $code): ${first#VIOLATION }"
    else
      echo "[self-test] inject=$kind -> ERRO: a violacao NAO foi detectada (exit $code, esperado token '$token')"
      grep -E '^UI VERIFY|^VIOLATION|SCRIPT ERROR' "$log" | head -10 || true
      FAIL=1
    fi
  done
  if [ "$FAIL" -eq 0 ]; then
    echo "SELF-TEST OK: 4/4 violacoes injetadas foram detectadas e reportadas."
  else
    echo "SELF-TEST FALHOU"
  fi
  exit "$FAIL"
fi

FAIL=0
TOTAL_SCREENS=0
TOTAL_NODES=0
TOTAL_IMAGES=0
TOTAL_RUNS=0
for combo in "pt|1280x720|:99" "pt|720x1280|:98" "en|1280x720|:99" "en|720x1280|:98"; do
  IFS='|' read -r lang res disp <<< "$combo"
  log="$TMP/verify_${lang}_${res}.log"
  run_case "$disp" "$res" "$lang" "$log"
  code=$?
  TOTAL_RUNS=$((TOTAL_RUNS + 1))
  summary="$(grep -E '^UI VERIFY' "$log" | head -1 || true)"
  if [ "$code" -eq 0 ] && echo "$summary" | grep -q "UI VERIFY OK"; then
    s="$(echo "$summary" | sed -nE 's/.*screens=([0-9]+).*/\1/p')"
    n="$(echo "$summary" | sed -nE 's/.*nodes=([0-9]+).*/\1/p')"
    i="$(echo "$summary" | sed -nE 's/.*images=([0-9]+).*/\1/p')"
    TOTAL_SCREENS=$((TOTAL_SCREENS + ${s:-0}))
    TOTAL_NODES=$((TOTAL_NODES + ${n:-0}))
    TOTAL_IMAGES=$((TOTAL_IMAGES + ${i:-0}))
    echo "[$lang $res] OK — ${summary#UI VERIFY OK }"
  else
    FAIL=1
    echo "[$lang $res] FALHOU (exit $code)"
    if [ -n "$summary" ]; then echo "  $summary"; fi
    grep -E '^VIOLATION|SCRIPT ERROR' "$log" | head -60 | sed 's/^/  /' || true
    if [ -z "$summary" ]; then tail -15 "$log" | sed 's/^/  log: /'; fi
  fi
done

echo "----------------------------------------------------------------"
echo "UI VERIFY TOTAL: execucoes=$TOTAL_RUNS telas=$TOTAL_SCREENS imagens=$TOTAL_IMAGES nos=$TOTAL_NODES violacoes=$([ "$FAIL" -eq 0 ] && echo 0 || echo '>=1')"
exit "$FAIL"
