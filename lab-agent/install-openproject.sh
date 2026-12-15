#!/usr/bin/env bash
# Installe OpenProject (édition Community, image Docker officielle tout-en-un) sur le lab agent.
# Usage : sudo OP_HOST=projets.exemple.be ./install-openproject.sh
# Variables : OP_HOST (défaut: IP/hostname local) | OP_PORT (8080) | OP_VERSION (16) | OP_HTTPS (false)
set -euo pipefail

OP_PORT="${OP_PORT:-8080}"
OP_VERSION="${OP_VERSION:-16}"
OP_HTTPS="${OP_HTTPS:-false}"
OP_HOST="${OP_HOST:-$(hostname -I 2>/dev/null | awk '{print $1}')}"
OP_HOST="${OP_HOST:-localhost}"
OP_DIR="${OP_DIR:-/opt/openproject}"

# 1. Docker
if ! command -v docker >/dev/null 2>&1; then
  echo ">> Docker absent : installation"
  curl -fsSL https://get.docker.com | sh
fi

# 2. Dossiers de données persistants
mkdir -p "$OP_DIR/pgdata" "$OP_DIR/assets"

# 3. Clé secrète (générée une seule fois, conservée)
SECRET_FILE="$OP_DIR/secret_key_base"
[ -f "$SECRET_FILE" ] || { openssl rand -hex 64 > "$SECRET_FILE"; chmod 600 "$SECRET_FILE"; }

# 4. Lancement (redémarre seul après un reboot)
docker rm -f openproject >/dev/null 2>&1 || true
docker run -d --name openproject --restart unless-stopped \
  -p "${OP_PORT}:80" \
  -e OPENPROJECT_SECRET_KEY_BASE="$(cat "$SECRET_FILE")" \
  -e OPENPROJECT_HOST__NAME="${OP_HOST}:${OP_PORT}" \
  -e OPENPROJECT_HTTPS="${OP_HTTPS}" \
  -e OPENPROJECT_DEFAULT__LANGUAGE=fr \
  -v "$OP_DIR/pgdata:/var/openproject/pgdata" \
  -v "$OP_DIR/assets:/var/openproject/assets" \
  "openproject/openproject:${OP_VERSION}"

cat <<MSG

OpenProject démarre (1 à 3 minutes au premier lancement).
URL        : http://${OP_HOST}:${OP_PORT}
Connexion  : admin / admin (changement du mot de passe demandé à la 1re connexion)
Logs       : docker logs -f openproject
Sauvegarde : ${OP_DIR}/pgdata et ${OP_DIR}/assets
Mise à jour: relancer avec OP_VERSION=<nouvelle version> (les données sont conservées)
Pour HTTPS : placer un reverse proxy (Caddy/Nginx) devant et relancer avec OP_HTTPS=true OP_PORT=<port interne>.
MSG
