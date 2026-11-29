#!/usr/bin/env bash
# AVISO: script de la versión anterior (MySQL + tabla simple + pool "puntdejoc").
# Si lo ejecutas, sustituye el montaje actual (MariaDB con el proyecto de Eric).
# Pruebas del encargo 3 que necesitan sudo: persistencia e incidencia controlada.
# Uso: sudo bash ~/Documentos/PorjectePuntJoc/puntdejoc_servidor/pruebas_sudo.sh
clas() { curl -s http://localhost/ | sed -n '/class="clasificacion"/,/<\/table>/p' | grep -o "<td>[^<]*</td>" | sed 's/<[^>]*>//g' | paste - - -; }

echo "== Persistencia: reinicio MySQL y PHP-FPM =="
systemctl restart mysql php8.5-fpm
systemctl is-active mysql php8.5-fpm
clas

echo "== Incidencia: paro MySQL =="
systemctl stop mysql
curl -s -o /dev/null -w "HTTP %{http_code}\n" http://localhost/
grep "Punt de Joc" /var/log/apache2/error.log | tail -n 1
echo "== Recuperación: arranco MySQL =="
systemctl start mysql
curl -s -o /dev/null -w "HTTP %{http_code}\n" http://localhost/
clas
