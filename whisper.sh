#!/usr/bin/env bash
set -euo pipefail

# Ruta al directorio donde está el compose de whisper
BASE_DIR="/local/work/repos/local-llm-toolkit"
WHISPER_DIR="${BASE_DIR}/whisper"
NETWORK_NAME="whisper_net"
CONTAINER_NAME="whisper"
# Cambia el puerto si lo expusiste al host (ej. http://127.0.0.1:8001/v1)
API_URL="http://127.0.0.1:8001/v1"

usage() {
  cat <<EOF
Uso: $(basename "$0") <comando> [opciones]

Comandos:
  start             Crea la red (si falta) y levanta Whisper en segundo plano
  stop              Detiene y elimina el contenedor de Whisper
  restart           Reinicia el servicio Whisper
  status            Muestra estado del contenedor, uso de CPU/RAM y modelos cargados
  logs [-f]         Muestra los logs (usa -f para seguirlos en tiempo real)
  update            Descarga la última imagen y recrea el contenedor
  test <audio>      Envía un fichero de audio de prueba y muestra la transcripción
  shell             Abre una shell dentro del contenedor
EOF
}

ensure_network() {
  if ! docker network inspect "$NETWORK_NAME" >/dev/null 2>&1; then
    echo "[*] Creando red Docker '$NETWORK_NAME'..."
    docker network create "$NETWORK_NAME"
  fi
}

compose() {
  docker compose -f "${WHISPER_DIR}/compose.yaml" --project-directory "$WHISPER_DIR" "$@"
}

cmd="${1:-}"
shift || true

case "$cmd" in
  start)
    ensure_network
    mkdir -p "${WHISPER_DIR}/data/whisper"
    compose up -d
    ;;
  stop)
    compose down
    ;;
  restart)
    ensure_network
    compose restart
    ;;
  status)
    compose ps
    echo "--- Recursos ---"
    docker stats --no-stream "$CONTAINER_NAME" 2>/dev/null || true
    echo "--- API / Modelos ---"
    docker exec "$CONTAINER_NAME" curl -sf http://localhost:8000/v1/models 2>/dev/null || echo "API no accesible o iniciando..."
    echo ""
    ;;
  logs)
    compose logs --tail=50 "$@"
    ;;
  update)
    ensure_network
    compose pull
    compose up -d --force-recreate
    ;;
  test)
    audio_file="${1:-}"
    if [[ -z "$audio_file" || ! -f "$audio_file" ]]; then
      echo "Error: indica un fichero de audio válido. Ej: $0 test nota.ogg" >&2
      exit 1
    fi
    curl -s "${API_URL}/audio/transcriptions" \
      -F "file=@${audio_file}" \
      -F "model=Systran/faster-whisper-small" \
      -F "language=es" | jq .
    ;;
  shell)
    docker exec -it "$CONTAINER_NAME" /bin/bash
    ;;
  *)
    usage
    exit 1
    ;;
esac
