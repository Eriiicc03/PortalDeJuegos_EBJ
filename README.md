# Punto de Juego · Portal de juegos

Portal de la asociación Punto de Juego. Desde la etapa 3 (AEA3) los datos (actividades, inscripciones, rondas y partidas) se guardan en MariaDB y el portal los lee con PDO en cada petición.

## Estructura

| Ruta | Contenido |
|---|---|
| `public/index.php` | Portal: consultas a la base, plantilla HTML y CSS en un bloque `<style>` |
| `public/resultats.php` | Registro de resultados de laboratorio, desactivado (`ALLOW_LAB_WRITE=0` → 403) |
| `src/funciones.php` | Conexión PDO, escapado `h()` y cálculo de la clasificación (fuera de la carpeta pública) |
| `sql/` | Creación, carga, cuenta web, consultas, actualización y pruebas de restricciones, numerados por orden de ejecución |
| `scripts/instalar.sh` | Crea y carga la base, crea la cuenta, configura FPM y despliega |
| `docs/BASE-DE-DATOS.md` | Análisis del modelo, orden de dependencias, permisos, pruebas y límites del esquema |
| `docs/evidencias/` | Evidencias individuales de cada integrante (no se sirven por web) |
| `java/tornejos.war` | Aplicación Java de torneos (etapa 4) para Tomcat 10.1 |
| `java/tornejos.xml.example` | Plantilla de la configuración JNDI, sin credenciales |
| `READMEDATABASE.md` | Material de apoyo del encargo 3 (SQL de creación y carga) |
| `contenedores/` | Etapa 5: los cuatro servicios en Docker (`compose.yaml`, Dockerfiles, SQL de inicialización y web estática) |

## Versiones

- Entrega estática: etiqueta `v1-estatica` (`git checkout v1-estatica`).
- Versión PHP sin base de datos: commit `91a5b56`.
- Versión PHP + MariaDB: rama `eric/aea3-bdd`.
- Aplicación Java de torneos: `java/tornejos.war`, sha256 `9777a16281051ab6a289939abd364edc2583544c3c26edb9571a4407e30db336` (MariaDB Connector/J 3.5.11 incluido), rama `eric/aea4-java`.
- Despliegue en contenedores: carpeta `contenedores/`, rama `eric/aea5-docker`.

## Requisitos

Apache 2.4 con PHP-FPM 8.2+ (`proxy_fcgi`), extensión `pdo_mysql` y MariaDB local.

## Instalación y despliegue

```bash
bash scripts/instalar.sh
```

Pide la contraseña de `sudo` y la de la cuenta web `puntdejoc`, que no se guarda en Git. Pasos que ejecuta (detalle en [docs/BASE-DE-DATOS.md](docs/BASE-DE-DATOS.md)):

1. `sql/01-creacion.sql` y `sql/02-carga.sql` con la cuenta administradora.
2. `sql/03-cuenta.sql`: `puntdejoc@localhost` con solo `SELECT`.
3. `/etc/php/8.5/fpm/pool.d/zz-puntdejoc.conf` con `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD` y `ALLOW_LAB_WRITE=0`, y recarga de FPM.
4. `public/` → `/var/www/html` y `src/` → `/var/www/src`.

URL local: `http://localhost/`.

Pruebas del encargo:

```bash
mariadb -u puntdejoc -p puntdejoc < sql/04-consultas.sql            # consultas
sudo mariadb < sql/05-actualizacion.sql                             # UPDATE partida 3
sudo mariadb --force -v puntdejoc < sql/06-pruebas-restricciones.sql # errores esperados
```

## Aplicación Java (Tomcat)

Requisitos: JDK 17 o 21 y Tomcat 10.1 (en Ubuntu: `openjdk-21-jdk-headless` y `tomcat10`). Apache, PHP-FPM y MariaDB se mantienen.

1. Tomcat solo en local: en `/etc/tomcat10/server.xml`, `<Connector port="8080" address="127.0.0.1" ...>`.
2. Cuenta Java (`SELECT` en `puntdejoc.*` y `UPDATE` solo de `resultat` en `partides`): editar la contraseña de `sql/07-cuenta-java.sql` y ejecutar `sudo mariadb < sql/07-cuenta-java.sql`.
3. Configuración JNDI fuera del WAR: copiar `java/tornejos.xml.example` en `/etc/tomcat10/Catalina/localhost/tornejos.xml`, poner la contraseña, y `sudo chown root:tomcat` + `sudo chmod 640`.
4. Despliegue: `sudo cp java/tornejos.war /var/lib/tomcat10/webapps/`. No va en la raíz de Apache.
5. Comprobar `http://127.0.0.1:8080/tornejos/`. Logs en `/var/log/tomcat10/`.

Las credenciales reales no se guardan en Git (`tornejos.xml` está en `.gitignore`).

## Despliegue en contenedores (Docker)

Los mismos servicios (Apache, PHP-FPM, MariaDB y Tomcat) en contenedores, sin tocar la instalación nativa. Todo está en `contenedores/` y los comandos se ejecutan desde esa carpeta.

Requisitos: Docker Engine con el plugin Compose (no Docker Desktop) y los puertos 8081, 8082 y 9443 libres. Versiones probadas: Docker Engine 29.10.0, Docker Compose v5.6.0.

### Servicios

| Servicio | Imagen base | Puerto en el anfitrión | Función |
|---|---|---|---|
| `web` | `httpd:2.4` | `127.0.0.1:8081` → 80 | Apache; envía los `.php` a `php:9000` por FastCGI |
| `php` | `php:8.3-fpm` + `pdo_mysql` | — (9000 interno) | Ejecuta el portal y lee la base con `portal_lectura` (solo `SELECT`) |
| `db` | `mariadb:10.11` | — (3306 interno) | Base `puntdejoc`; datos en el volumen `dades` |
| `java` | `tomcat:10.1-jdk17-temurin` | `127.0.0.1:8082` → 8080 | `tornejos.war`; registra resultados con `portal_java` (`UPDATE` solo de `resultat`) |

```
Navegador ─► 127.0.0.1:8081 ─► web ─► php:9000 ─┐
          └► 127.0.0.1:8082 ─► java ────────────┴─► db:3306 ─► volumen dades
                 (red interna "aplicacion")
```

- Los contenedores se comunican por **nombre de servicio** en la red `aplicacion` (`php`, `db`), nunca por `localhost`.
- Solo se publican 8081 y 8082, y solo en `127.0.0.1`. MariaDB y PHP-FPM no son accesibles desde fuera.
- Las contraseñas están en `contenedores/.env`, que no se sube a Git. Compose las pasa como variables de entorno; `java/tornejos.xml` lee `${JAVA_DB_PASSWORD}`.
- El código de PHP y el WAR se copian en las imágenes con `COPY`: si cambian, hay que reconstruir (`docker compose up --build -d web php`).
- Los datos viven en el volumen `aea2-contenedores_dades`, independiente del MariaDB nativo (`/var/lib/mysql`).

### 1. Primera prueba: web estática

```bash
docker run -d --name aea2-apache -p 127.0.0.1:8081:80 \
  --mount type=bind,source="$(pwd)/estatica",target=/usr/local/apache2/htdocs,readonly httpd:2.4
docker logs aea2-apache
```

`http://127.0.0.1:8081/` sirve la web estática del equipo (`estatica/`) mediante un *bind mount* de solo lectura: un cambio en los archivos se ve al recargar, sin reiniciar. Antes de Compose hay que liberar el puerto: `docker stop aea2-apache`.

### 2. Portainer (panel de administración)

```bash
docker volume create portainer_data
docker run -d -p 127.0.0.1:9443:9443 --name portainer --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock -v portainer_data:/data portainer/portainer-ce:lts
```

Abrir `https://localhost:9443` y crear el usuario administrador en los primeros 5 minutos (si caduca: `docker restart portainer`).

### 3. Preparar y arrancar los cuatro servicios

```bash
cp .env.example .env && chmod 600 .env
# Poner en DB_ROOT_PASSWORD, PHP_DB_PASSWORD y JAVA_DB_PASSWORD el resultado de: openssl rand -hex 16
docker compose config --quiet            # validar
docker compose up --build -d db          # esperar a "healthy"
docker compose up --build -d web         # arranca también php
docker compose up --build -d java
docker compose ps
```

En el primer arranque (volumen vacío) MariaDB ejecuta `sql/10-esquema.sql`, `sql/20-datos.sql` y `sql/30-permisos.sh`. No se vuelven a ejecutar mientras exista el volumen.

- Portal PHP: `http://127.0.0.1:8081/`
- Gestión de torneos: `http://127.0.0.1:8082/tornejos/`

### Menú por encargos

La web del contenedor reúne el trabajo de todas las etapas. Cada página tiene el mismo menú, con un acceso por encargo:

| Menú | Encargo | Ruta | Archivo |
|---|---|---|---|
| Inicio · Torneo · Actividades | 1 · Web estática | `/estatica/` | `contenedores/estatica/*.html` |
| PHP | 2 · Web dinámica (datos en arrays) | `/dinamica/` | `contenedores/php/public/dinamica/index.php` |
| Base de datos | 3 · Portal con MariaDB | `/` | `contenedores/php/public/index.php` |
| Gestión de torneos | 4 · Java y Tomcat | `http://127.0.0.1:8082/tornejos/` | `contenedores/java/tornejos.war` |
| Docker | 5 · Contenedores | `/docker.php` | `contenedores/php/public/docker.php` |

- Las páginas PHP incluyen el menú desde `contenedores/php/public/menu.php`. Las estáticas lo llevan escrito con rutas relativas, para que sigan funcionando en la primera prueba con `aea2-apache`; ahí solo responden los tres enlaces del encargo 1.
- `web/Dockerfile` copia `estatica/` en `/var/www/html/estatica/`.
- `/docker.php` muestra en vivo qué contenedores responden: versión de Apache, contenedor PHP y contenedor y versión de MariaDB.
- La aplicación Java es el WAR cerrado: no lleva este menú.

### 4. Pruebas realizadas

| Prueba | Resultado |
|---|---|
| Web estática en el contenedor | Las tres páginas, CSS y JS → 200; ruta inexistente → 404 |
| Arranque de los cuatro servicios | `db` healthy; PHP 200, Java 200, `resultats.php` 403 (desactivado) |
| Datos iniciales | Aina 3, Cris 1, Dani 1, Biel 0 |
| Victoria de B en la partida 3 (Aina / Cris) desde Java | Al recargar PHP, Cris pasa a 4 puntos y queda primero |
| `docker compose down` + `docker compose up -d` | El resultado se conserva (volumen `dades`) |
| `docker compose stop db` | PHP y Java → 503; log de php: `getaddrinfo for db failed` |
| `docker compose start db` | `db` healthy de nuevo; PHP y Java → 200 con los datos intactos |
| Menú: las 6 páginas del sitio y Java | Todas → 200, con los 7 enlaces |

### Comandos útiles

```bash
docker compose ps                        # estado
docker compose logs web php db java      # registros
docker compose stop / start              # parar / arrancar sin borrar
docker compose down                      # borra contenedores y red; el volumen se conserva
```

No usar `docker compose down -v` ni `docker system prune`: borran el volumen y los datos.

### Incidencia: Docker Desktop

Con Docker Desktop instalado, el contexto activo pasa a `desktop-linux` y `docker` deja de usar el Engine del sistema. Para volver al Engine:

```bash
docker context use default
sudo systemctl enable --now docker
```

## Evidencias

- Eric: [PHP + MariaDB](docs/evidencias/Eric/eric.md) · [Java + Tomcat](docs/evidencias/Eric/eric-java.md) · [Contenedores](docs/evidencias/Eric/eric-docker.md)
