#!/usr/bin/env bash
# AVISO: script de la versión anterior (MySQL + tabla simple + pool "puntdejoc").
# Si lo ejecutas, sustituye el montaje actual (MariaDB con el proyecto de Eric).
# Cambia el servidor de base de datos de MariaDB a MySQL Server 8.4.
# Uso: sudo bash ~/Documentos/PorjectePuntJoc/puntdejoc_servidor/cambiar_a_mysql.sh
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecútalo con sudo"; exit 1; }

D="$(cd "$(dirname "$0")" && pwd)"
USER_HOME="$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)"
WEB_PW="$(sed -n 's/^password=//p' "$USER_HOME/.puntdejoc_web.cnf")"
STAMP="$(date +%Y%m%d-%H%M%S)"

echo "== 1. Copia de seguridad de la base en MariaDB =="
mkdir -p "$D/antiguo"
if systemctl is-active --quiet mariadb; then
  mariadb-dump --databases puntdejoc > "$D/antiguo/backup-mariadb-$STAMP.sql"
  chown "${SUDO_USER:-root}": "$D/antiguo/backup-mariadb-$STAMP.sql"
  systemctl stop mariadb
fi

echo "== 2. Quitar MariaDB =="
DEBIAN_FRONTEND=noninteractive apt-get purge -y 'mariadb-*' galera-4 mysql-common || true
DEBIAN_FRONTEND=noninteractive apt-get autoremove -y
[ -d /var/lib/mysql ] && mv /var/lib/mysql "/var/lib/mysql.mariadb-$STAMP"
[ -d /etc/mysql ] && mv /etc/mysql "/etc/mysql.mariadb-$STAMP"

echo "== 3. Instalar MySQL Server =="
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y mysql-server mysql-client php8.5-mysql
systemctl enable --now mysql

echo "== 4. Base, datos y cuentas =="
mysql < "$D/sql/01-esquema.sql"
mysql < "$D/sql/02-datos.sql"
mysql < "$D/sql/05-tabla-simple.sql"
sed "s/__WEB_PASSWORD__/${WEB_PW}/g" "$D/sql/00-cuentas.sql" | mysql

echo "== 5. Reiniciar PHP-FPM y Apache =="
systemctl restart php8.5-fpm apache2

echo "== Hecho =="
mysql -e "SELECT VERSION()"
systemctl is-active mysql php8.5-fpm apache2
