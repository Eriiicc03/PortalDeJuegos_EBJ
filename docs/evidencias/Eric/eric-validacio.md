# PuntDeJoc: estado del despliegue

**Repositorio:** https://github.com/Oskar2305/PuntDeJoc
**Fecha:** 17/12/2026

---

## ✅ Funciona

Comprobado con peticiones HTTP (respuesta 200). En las páginas con base de datos también se ha comprobado que salen datos.

| Encargo        | Página               | URL                                         | Comprobación                                |
| -------------- | -------------------- | ------------------------------------------- | ------------------------------------------- |
| 1. Estática    | Inicio               | http://127.0.0.1:8000/index.html            | Responde 200                                |
| 1. Estática    | Actividades          | http://127.0.0.1:8000/activitats.html       | Responde 200                                |
| 1. Estática    | Torneo               | http://127.0.0.1:8000/torneig.html          | Responde 200                                |
| 2. PHP         | Actividades PHP      | http://127.0.0.1:8000/public/activitats.php | Responde 200                                |
| 3. MariaDB     | Clasificación        | http://127.0.0.1:8000/public/index.php      | Muestra la clasificación con datos de la BD |
| 3. MariaDB     | Registrar resultados | http://127.0.0.1:8000/public/resultats.php  | Responde 200                                |
| 4. Java/Tomcat | Torneos              | http://127.0.0.1:8080/tornejos/             | Muestra las 6 partidas de la BD             |

---

## ⚠️ Funciona, pero no como dice la guía

| Encargo        | Qué dice la guía                                    | Problema                                                                                                | Cómo se ha resuelto                                                                |
| -------------- | --------------------------------------------------- | ------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------- |
| 1. Estática    | Apache + `/var/www/html`                            | Sin `sudo` no se puede arrancar Apache ni escribir en `/var/www/html`                                   | Servidor de PHP (`php -S`) en el puerto **8000**                                   |
| 2. PHP         | Apache + PHP-FPM                                    | Hace falta `sudo`                                                                                       | Servidor de PHP (`php -S`); PHP 8.5 ya estaba instalado                            |
| 3. MariaDB     | Servicio `mariadb` del sistema                      | Sin `sudo`, y AppArmor no deja a MariaDB escribir en la carpeta personal                                | Instancia propia con los datos en `/tmp/...`: **se pierden al reiniciar**          |
| 3. MariaDB     | Poner usuario y contraseña en `public/index.php`    | Esas variables no se usan: el código lee `DB_HOST`, `DB_USER` y `DB_PASSWORD` desde `src/funciones.php` | Se pasan como variables de entorno                                                 |
| 4. Java/Tomcat | `systemctl` + `/etc/tomcat10` + `/var/lib/tomcat10` | Hace falta `sudo`                                                                                       | Instancia propia de Tomcat en `~/.puntdejoc-run/tomcat` con la misma configuración |

---

## ❌ No funciona o falta

| Encargo    | Problema                             | Detalle                                                                                                                                                                           |
| ---------- | ------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 3. MariaDB | **Falta el SQL original**            | Las guías mencionan un Markdown con las tablas que no está en el repo. Las tablas se han deducido del código y los datos de prueba son inventados (`~/.puntdejoc-run/schema.sql`) |
| 5. Docker  | **No se ha hecho**                   | Faltan `intalacioDockerCompose.sh`, `compose.yaml`, `.env.example` y la carpeta `estatica`. El servicio de Docker está parado y arrancarlo necesita `sudo`                        |
| 5. Docker  | Puertos 8081, 8082 y 9443            | No hay nada escuchando en esos puertos (web, Java y Portainer en contenedores)                                                                                                    |
| Menú       | Enlace **"05 - Docker"**             | Apunta a `127.0.0.1:8081`, donde no hay nada                                                                                                                                      |
| Menú       | Enlaces 01 a 03 desde la página Java | Apuntan a `http://127.0.0.1/` (puerto 80, Apache), que no está activo                                                                                                             |
| README     | `README.md` vacío                    | Solo contiene el título `# PuntDeJocweb`                                                                                                                                          |

---

## 🔧 Cómo arrancarlo y pararlo

```bash
# Arrancar todo (si no existe la BD, la vuelve a crear)
~/.puntdejoc-run/start.sh

# Parar todo
pkill -f "mariadbd.*scratchpad"
pkill -f "php -S 127.0.0.1:8000"
CATALINA_BASE=~/.puntdejoc-run/tomcat /usr/share/tomcat10/bin/catalina.sh stop
```
