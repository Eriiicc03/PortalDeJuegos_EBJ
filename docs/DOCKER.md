# Cómo funciona el despliegue con Docker (encargo 5)

Los mismos servicios de los encargos anteriores (Apache, PHP-FPM, MariaDB y Tomcat), cada uno en su contenedor, sin tocar la instalación nativa. Todo está en [`contenedores/`](../contenedores). Para instalarlo, sigue [INSTALACION.md](INSTALACION.md).

## Servicios

| Servicio | Imagen base | Puerto en tu PC | Función |
|---|---|---|---|
| `web` | `httpd:2.4` | `127.0.0.1:8081` → 80 | Apache: sirve la web y envía los `.php` a `php:9000` por FastCGI |
| `php` | `php:8.3-fpm` + `pdo_mysql` | — (9000 interno) | Ejecuta el portal y lee la base con `portal_lectura` (solo `SELECT`) |
| `db` | `mariadb:10.11` | — (3306 interno) | Base `puntdejoc`; datos en el volumen `dades` |
| `java` | `tomcat:10.1-jdk17-temurin` | `127.0.0.1:8082` → 8080 | `tornejos.war`; registra resultados con `portal_java` (`UPDATE` solo de `resultat`) |
| `portainer` (aparte) | `portainer/portainer-ce:lts` | `127.0.0.1:9443` | Panel web para ver y manejar los contenedores |

```
                 ┌───────────── red interna "aplicacion" ─────────────┐
Navegador ─► 127.0.0.1:8081 ─► web (Apache) ─► php:9000 (PHP-FPM) ─┐  │
          └► 127.0.0.1:8082 ─► java (Tomcat) ──────────────────────┴─► db:3306 (MariaDB)
                 └─────────────────────────────────────────────────────┘      │
                                                               volumen "dades" (los datos)
```

- **Rango de la red.** `compose.yaml` fija la red en `10.254.100.0/24`. El rango por defecto de Docker (`172.16.0.0/12`) choca con la red del instituto: el aula virtual usa una IP interna de ese rango (ver [INSTALACION.md](INSTALACION.md#red-del-instituto-aula-virtual)).
- **Por nombre, no por `localhost`.** Dentro de la red `aplicacion`, cada contenedor encuentra a los demás por el nombre del servicio (`php`, `db`). `localhost` dentro de un contenedor es el propio contenedor.
- **Solo dos puertos abiertos.** Se publican 8081 y 8082, y solo en `127.0.0.1`: nadie de fuera de tu PC puede entrar. MariaDB y PHP-FPM no se publican.
- **Contraseñas.** Están en `contenedores/.env` (lo crea `scripts/preparar-docker.sh`, permisos 600, ignorado por Git). Compose las pasa como variables de entorno; `java/tornejos.xml` lee `${JAVA_DB_PASSWORD}`.
- **Datos.** Viven en el volumen `aea2-contenedores_dades`, fuera de los contenedores: `docker compose down` no los borra. Los scripts de `sql/` solo se ejecutan la primera vez, con el volumen vacío. Es independiente del MariaDB nativo.
- **Código copiado.** El PHP, la web estática y el WAR se copian dentro de las imágenes (`COPY`). Si cambias algo: `docker compose up --build -d`.

## Arranque ordenado

`compose.yaml` define las dependencias: `db` tiene un *healthcheck*, y `php` y `java` no arrancan hasta que `db` está **healthy**; `web` espera a `php`. Por eso basta un solo `docker compose up --build -d`.

## Menú por encargos

La web del contenedor reúne el trabajo de todas las etapas. Cada página tiene el mismo menú, con un acceso por encargo:

| Menú | Encargo | Ruta | Archivo |
|---|---|---|---|
| Inicio · Torneo · Actividades | 1 · Web estática | `/estatica/` | `contenedores/estatica/*.html` |
| PHP | 2 · Web dinámica (datos en arrays) | `/dinamica/` | `contenedores/php/public/dinamica/index.php` |
| Base de datos | 3 · Portal con MariaDB | `/` | `contenedores/php/public/index.php` |
| Gestión de torneos | 4 · Java y Tomcat | `http://127.0.0.1:8082/tornejos/` | `contenedores/java/tornejos.war` |
| Docker | 5 · Contenedores | `/docker.php` | `contenedores/php/public/docker.php` |

- Las páginas PHP cargan el menú de `contenedores/php/public/menu.php`; las estáticas lo llevan escrito con rutas relativas.
- `web/Dockerfile` copia `estatica/` en `/var/www/html/estatica/`.
- `/docker.php` muestra en vivo qué contenedores responden (versión de Apache, contenedor PHP, contenedor y versión de MariaDB).
- La aplicación Java es un WAR ya compilado: no lleva este menú.

## Primera prueba: web estática con un *bind mount*

Antes de Compose, el encargo pide servir la web estática con un solo contenedor:

```bash
cd contenedores
docker run -d --name aea2-apache -p 127.0.0.1:8081:80 \
  --mount type=bind,source="$(pwd)/estatica",target=/usr/local/apache2/htdocs,readonly httpd:2.4
```

El contenedor lee directamente la carpeta `estatica/` de tu PC (solo lectura): si cambias un archivo, se ve al recargar, sin reconstruir. Usa el mismo puerto que `web`, así que no pueden estar encendidos a la vez (`docker compose stop web` antes de `docker start aea2-apache`). En esta prueba solo responden los tres enlaces del encargo 1 del menú.

## WAR de Java: por qué no es el de la rama 4

El `tornejos.war` de la etapa 4 solo acepta peticiones de `127.0.0.1`. En Docker llegan desde la red interna (`172.x`) y responde 403. `contenedores/java/tornejos.war` es la versión del laboratorio: la misma aplicación, con una sola diferencia en `index.jsp`, que acepta la red de Docker cuando `tornejos.xml` define `labContainerAccess=true`.

## Pruebas realizadas

Probado en Ubuntu 26.04 con Docker Engine 29.10.0 y Compose 5.6.0.

| Prueba | Resultado |
|---|---|
| Web estática en `aea2-apache` | Páginas, CSS y JS → 200; ruta inexistente → 404 |
| Arranque de los cuatro servicios | `db` healthy; PHP 200, Java 200, `resultats.php` 403 (desactivado) |
| Datos iniciales | Aina 3, Cris 1, Dani 1, Biel 0 |
| Victoria de B en la partida 3 (Aina / Cris) desde Java | Al recargar PHP, Cris pasa a 4 puntos y queda primero |
| `docker compose down` + `docker compose up -d` | El resultado se conserva (volumen `dades`) |
| `docker compose stop db` | PHP y Java → 503; log de php: `getaddrinfo for db failed` |
| `docker compose start db` | `db` healthy de nuevo; PHP y Java → 200 con los datos intactos |
| Menú: las 6 páginas del sitio y Java | Todas → 200, con los 7 enlaces |
