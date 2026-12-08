#!/bin/bash
# Instala ou atualiza o Mover Rotas IA no Mac (Apple Silicon). No Terminal:
#   curl -fsSL https://raw.githubusercontent.com/Brutus05/mover-rotas-ia-releases/main/install.sh | bash
# Depois da primeira instalação, as próximas versões chegam pelo botão "Atualizar app" dentro do próprio app.
set -euo pipefail
REPO="Brutus05/mover-rotas-ia-releases"
APP="Mover Rotas IA"
fail() { echo "✖ $*" >&2; exit 1; }

[ "$(uname)" = "Darwin" ] || fail "Este instalador é só para Mac."
[ "$(uname -m)" = "arm64" ] || fail "Este app é para Mac com chip Apple (M1 ou mais novo)."

TMP=$(mktemp -d /tmp/moverrotas.XXXXXX)
trap 'rm -rf "${TMP}"' EXIT

echo "==> Procurando a versão mais nova…"
curl -fsSL "https://github.com/${REPO}/releases/latest/download/latest.json" -o "${TMP}/latest.json" \
  || fail "Não consegui baixar as informações da versão. Confira a internet."
VER=$(plutil -extract version raw -o - "${TMP}/latest.json")
URL=$(plutil -extract url raw -o - "${TMP}/latest.json")
SHA=$(plutil -extract sha256 raw -o - "${TMP}/latest.json")
case "${URL}" in "https://github.com/${REPO}/releases/download/"*) ;; *) fail "Link de download inesperado.";; esac

echo "==> Baixando o ${APP} v${VER}…"
curl -fL --progress-bar "${URL}" -o "${TMP}/app.zip" || fail "Falha no download."
[ "$(shasum -a 256 "${TMP}/app.zip" | awk '{print $1}')" = "${SHA}" ] || fail "O arquivo baixado não confere (SHA-256). Nada foi instalado."

ditto -x -k "${TMP}/app.zip" "${TMP}/novo" || fail "Não deu para descompactar."
[ -d "${TMP}/novo/${APP}.app" ] || fail "O pacote baixado não tem o app."

DEST="/Applications"
[ -w "${DEST}" ] || { DEST="$HOME/Applications"; mkdir -p "${DEST}"; }

if pgrep -f "${APP}.app/Contents/MacOS/" >/dev/null 2>&1; then
  echo "==> Fechando o app aberto…"
  osascript -e "quit app \"${APP}\"" >/dev/null 2>&1 || true
  for _ in $(seq 1 30); do pgrep -f "${APP}.app/Contents/MacOS/" >/dev/null 2>&1 || break; sleep 1; done
fi

if [ -d "${DEST}/${APP}.app" ]; then
  rm -rf "${DEST}/${APP} (anterior).app"
  mv "${DEST}/${APP}.app" "${DEST}/${APP} (anterior).app"
fi
mv "${TMP}/novo/${APP}.app" "${DEST}/${APP}.app" || { [ -d "${DEST}/${APP} (anterior).app" ] && mv "${DEST}/${APP} (anterior).app" "${DEST}/${APP}.app"; fail "Não deu para instalar em ${DEST}."; }
xattr -cr "${DEST}/${APP}.app" 2>/dev/null || true

echo "✔ ${APP} v${VER} instalado em ${DEST}."
open "${DEST}/${APP}.app"
