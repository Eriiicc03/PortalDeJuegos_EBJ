#!/usr/bin/env bash
# AVISO: script de la versión anterior (MySQL + tabla simple + pool "puntdejoc").
# Si lo ejecutas, sustituye el montaje actual (MariaDB con el proyecto de Eric).
# Encargo 3 · Punt de Joc: MySQL Server + PHP-FPM (pool propio con variables de entorno) + Apache.
# Uso:  sudo bash ~/Documentos/PorjectePuntJoc/puntdejoc_servidor/instalar.sh
# No toca el repositorio. Es idempotente: se puede volver a ejecutar.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Ejecútalo con sudo"; exit 1; }

D="$(cd "$(dirname "$0")" && pwd)"
USER_HOME="$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)"
WEB_PW="$(sed -n 's/^password=//p' "$USER_HOME/.puntdejoc_web.cnf")"
[ -n "$WEB_PW" ] || { echo "Falta la contraseña en ~/.puntdejoc_web.cnf"; exit 1; }
PHPV=8.5

echo "== 0. XAMPP debe estar parado =="
if [ -x /opt/lampp/lampp ] && pgrep -f /opt/lampp >/dev/null; then
  /opt/lampp/lampp stop
fi
pgrep -f /opt/lampp >/dev/null && { echo "XAMPP sigue en marcha"; exit 1; } || echo "XAMPP parado"

echo "== 1. Paquetes =="
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  mysql-server mysql-client php${PHPV}-fpm php${PHPV}-mysql

echo "== 2. MySQL =="
systemctl enable --now mysql
if mysql -N -e "SHOW DATABASES LIKE 'puntdejoc'" | grep -q puntdejoc; then
  echo "La base puntdejoc ya existe: no se vuelve a cargar."
else
  mysql < "$D/sql/01-esquema.sql"
  mysql < "$D/sql/02-datos.sql"
  mysql < "$D/sql/05-tabla-simple.sql"
  echo "Base puntdejoc creada y cargada."
fi
sed "s/__WEB_PASSWORD__/${WEB_PW}/g" "$D/sql/00-cuentas.sql" | mysql

echo "== 3. Pool PHP-FPM propio con las variables de conexión =="
POOL=/etc/php/${PHPV}/fpm/pool.d/puntdejoc.conf
cat > "$POOL" <<POOLEOF
; Pool de PHP-FPM que atiende el portal Punt de Joc (/var/www/html)
[puntdejoc]
user = www-data
group = www-data
listen = /run/php/puntdejoc-fpm.sock
listen.owner = www-data
listen.group = www-data
listen.mode = 0660
pm = dynamic
pm.max_children = 5
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
; Solo llegan a PHP las variables definidas aquí
clear_env = yes
env[DB_HOST] = 127.0.0.1
env[DB_PORT] = 3306
env[DB_USER] = puntdejoc_web
env[DB_PASSWORD] = ${WEB_PW}
env[ALLOW_LAB_WRITE] = 0
POOLEOF
chmod 640 "$POOL"
php-fpm${PHPV} -t
systemctl enable --now php${PHPV}-fpm
systemctl restart php${PHPV}-fpm

echo "== 4. Apache: de mod_php a PHP-FPM =="
a2dismod -q php${PHPV} || true
a2enmod -q proxy proxy_fcgi setenvif
cat > /etc/apache2/conf-available/puntdejoc-fpm.conf <<'APEOF'
# Los .php de /var/www/html los ejecuta el pool "puntdejoc" de PHP-FPM
<Directory /var/www/html>
    <FilesMatch "\.php$">
        SetHandler "proxy:unix:/run/php/puntdejoc-fpm.sock|fcgi://localhost"
    </FilesMatch>
</Directory>
APEOF
a2enconf -q puntdejoc-fpm

echo "== 5. Despliegue: solo lo público en /var/www/html, src/ fuera =="
install -d -o root -g www-data -m 750 /var/www/src
install -o root -g www-data -m 640 "$D/src/funciones.php" /var/www/src/funciones.php
install -o "${SUDO_USER:-root}" -g www-data -m 664 "$D/www/index.php" /var/www/html/index.php
install -o "${SUDO_USER:-root}" -g www-data -m 664 "$D/www/resultats.php" /var/www/html/resultats.php

apache2ctl configtest
systemctl restart apache2

echo "== Hecho =="
systemctl is-active mysql php${PHPV}-fpm apache2
