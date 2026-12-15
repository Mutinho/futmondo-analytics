#!/usr/bin/env bash
# sofascore_go — Lanza el sync de Sofascore desde ESTA máquina (IP residencial).
#
# Por qué local: Sofascore bloquea (403) las IPs de datacenter (Fly, GitHub
# Actions, etc.). Desde una IP residencial el sync funciona. Este script corre
# backend/scripts/sync_sofascore_local.py, que escribe los ratings/stats en la
# base de datos Neon (usa DATABASE_URL del .env del proyecto).
#
# Uso:
#   sofascore_go            # sync completo
#   sofascore_go --verify   # solo prueba el endpoint (no escribe en BD)
#   sofascore_go <args>     # cualquier flag se pasa tal cual al script
set -euo pipefail

PROJECT_ROOT="/home/javi/futmondo-analytics"
SCRIPT="$PROJECT_ROOT/backend/scripts/sync_sofascore_local.py"

# Elegir intérprete de Python: preferir un venv del backend si tiene las deps,
# si no, el python3 del sistema (que ya las tiene instaladas).
PY="python3"
if [ -x "$PROJECT_ROOT/backend/.venv-verify/bin/python" ] \
   && "$PROJECT_ROOT/backend/.venv-verify/bin/python" -c "import curl_cffi,psycopg2,dotenv" 2>/dev/null; then
  PY="$PROJECT_ROOT/backend/.venv-verify/bin/python"
fi

echo "🏠 sofascore_go — sync desde IP residencial"

# Comprobación rápida de que salimos por una IP (y cuál), informativo.
IP=$(curl -s --max-time 8 https://api.ipify.org 2>/dev/null || echo "desconocida")
echo "   IP de salida: $IP"

# Verificar dependencias antes de arrancar (mensaje claro si faltan).
if ! "$PY" -c "import curl_cffi,psycopg2,dotenv" 2>/dev/null; then
  echo "❌ Faltan dependencias de Python. Instálalas con:" >&2
  echo "   $PY -m pip install curl_cffi psycopg2-binary python-dotenv --break-system-packages" >&2
  exit 1
fi

# Verificar DATABASE_URL (el script lo lee del .env, pero avisamos pronto).
if ! grep -q '^DATABASE_URL=' "$PROJECT_ROOT/.env" 2>/dev/null; then
  echo "⚠️  No encuentro DATABASE_URL en $PROJECT_ROOT/.env — el script podría fallar al conectar." >&2
fi

# Ejecutar desde backend/ (el script resuelve el .env en la raíz del proyecto).
cd "$PROJECT_ROOT/backend"
exec "$PY" "$SCRIPT" "$@"
