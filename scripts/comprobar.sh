#!/bin/bash
# Punto de Juego · Comprueba qué partes del proyecto responden, en Docker y en la instalación nativa.
# Uso, desde la raíz del repositorio:  bash scripts/comprobar.sh

comprobar() { # nombre, URL y código HTTP esperado
  local codigo
  codigo=$(curl -sk -o /dev/null -w '%{http_code}' --max-time 5 "$2")
  if [ "$codigo" = "$3" ]; then
    echo "  ✅ $1 → $2"
  else
    echo "  ❌ $1 → $2  (HTTP $codigo, se esperaba $3)"
  fi
}

command -v curl >/dev/null || { echo "Falta curl: sudo apt install curl  (Fedora: sudo dnf install curl)"; exit 1; }

echo "Docker (contenedores):"
comprobar "Encargo 1 · Web estática"       http://127.0.0.1:8081/estatica/index.html 200
comprobar "Encargo 2 · Web dinámica (PHP)" http://127.0.0.1:8081/dinamica/           200
comprobar "Encargo 3 · Base de datos"      http://127.0.0.1:8081/                    200
comprobar "Encargo 3 · resultats.php (403)" http://127.0.0.1:8081/resultats.php      403
comprobar "Encargo 4 · Gestión de torneos" http://127.0.0.1:8082/tornejos/           200
comprobar "Encargo 5 · Página Docker"      http://127.0.0.1:8081/docker.php          200
comprobar "Portainer"                      https://localhost:9443/                   200

echo
echo "Instalación nativa (sin Docker):"
comprobar "Encargo 3 · Portal en Apache"   http://localhost/                         200
comprobar "Encargo 4 · Tomcat"             http://127.0.0.1:8080/tornejos/           200

echo
echo "Si algo sale ❌, consulta «Problemas frecuentes» en docs/INSTALACION.md."
