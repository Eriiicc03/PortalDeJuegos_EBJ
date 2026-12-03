#!/bin/bash
# Punto de Juego · Prepara el despliegue con Docker (Ubuntu, Lubuntu, Fedora...)
# Uso, desde la raíz del repositorio:  bash scripts/preparar-docker.sh
# Crea contenedores/.env con tres contraseñas aleatorias (si no existe) y valida compose.yaml.
set -euo pipefail
cd "$(dirname "$0")/../contenedores"

command -v docker >/dev/null || { echo "❌ Docker no está instalado: sigue docs/INSTALACION.md, paso 1."; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "❌ Falta el plugin Docker Compose: sigue docs/INSTALACION.md, paso 1."; exit 1; }
if [ "$(docker context show 2>/dev/null)" = desktop-linux ]; then
  echo "⚠️  El contexto activo es Docker Desktop. Este proyecto usa Docker Engine: docker context use default"
fi

if [ -f .env ]; then
  echo "✅ contenedores/.env ya existe: se mantienen sus contraseñas (la base de datos se creó con ellas)."
else
  install -m 600 /dev/null .env
  # 32 caracteres hexadecimales por clave (solo letras y números, como exige sql/30-permisos.sh)
  for clave in DB_ROOT_PASSWORD PHP_DB_PASSWORD JAVA_DB_PASSWORD; do
    echo "$clave=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')" >> .env
  done
  echo "✅ contenedores/.env creado con tres contraseñas aleatorias (permisos 600, no se sube a Git)."
fi

docker compose config --quiet
echo "✅ compose.yaml correcto."
echo
echo "Siguiente paso:"
echo "  cd contenedores && docker compose up --build -d"
