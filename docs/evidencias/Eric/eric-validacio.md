# PuntDeJoc: estado del despliegue

**Repositorio:** https://github.com/Oskar2305/PuntDeJoc
**Fecha:** 17/12/2026

---

dd

## Funciona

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

## No funciona o falta

| Encargo    | Problema                             | Detalle                                                                                                                                                                           |
| ---------- | ------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 3. MariaDB | **Falta el SQL original**            | Las guías mencionan un Markdown con las tablas que no está en el repo. Las tablas se han deducido del código y los datos de prueba son inventados (`~/.puntdejoc-run/schema.sql`) |
| 5. Docker  | **No se ha hecho**                   | Faltan `intalacioDockerCompose.sh`, `compose.yaml`, `.env.example` y la carpeta `estatica`. El servicio de Docker está parado y arrancarlo necesita `sudo`                        |
| 5. Docker  | Puertos 8081, 8082 y 9443            | No hay nada escuchando en esos puertos (web, Java y Portainer en contenedores)                                                                                                    |
| Menú       | Enlace **"05 - Docker"**             | Apunta a `127.0.0.1:8081`, donde no hay nada                                                                                                                                      |
| Menú       | Enlaces 01 a 03 desde la página Java | Apuntan a `http://127.0.0.1/` (puerto 80, Apache), que no está activo                                                                                                             |
| README     | `README.md` vacío                    | Solo contiene el título `# PuntDeJocweb`                                                                                                                                          |

---
