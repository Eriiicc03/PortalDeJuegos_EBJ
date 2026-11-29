#!/usr/bin/env bash
# Encargo 2 · 4.7 Incidencia y recuperación (PHP-FPM parado) + corrección del aviso AH00558.
# Uso: sudo bash ~/Documentos/PorjectePuntJoc/puntdejoc_servidor/prueba_incidencia.sh
# La salida se guarda también en salida_incidencia.txt
D="$(cd "$(dirname "$0")" && pwd)"
{
echo "### Incidencia: paro PHP-FPM"
systemctl stop php8.5-fpm
curl -sI http://localhost/index.php | head -n 1
tail -n 2 /var/log/apache2/error.log
echo "### Recuperación: arranco PHP-FPM"
systemctl start php8.5-fpm
sleep 1
curl -sI http://localhost/index.php | head -n 1

echo "### AH00558 antes"
apache2ctl configtest 2>&1
echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf
a2enconf servername
apache2ctl configtest 2>&1
systemctl reload apache2
echo "### AH00558 después"
apache2ctl configtest 2>&1
apache2ctl -M 2>&1 | grep -c AH00558
} 2>&1 | tee "$D/salida_incidencia.txt"
chown "${SUDO_USER:-root}": "$D/salida_incidencia.txt"
