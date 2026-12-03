# Evidencias — Eric (AEA5 · Contenedores)

## Versiones

| Componente | Versión |
|---|---|
| Sistema | Ubuntu 26.04.1 LTS |
| Docker Engine | 29.10.0 (cliente 29.9.3) |
| Docker Compose | 5.6.0 |
| Portainer | `portainer/portainer-ce:lts` |
| Apache (`web`) | `httpd:2.4` → Apache 2.4.71 |
| PHP-FPM (`php`) | `php:8.3-fpm` → PHP 8.3.37 |
| MariaDB (`db`) | `mariadb:10.11` → 10.11.20 |
| Tomcat (`java`) | `tomcat:10.1-jdk17-temurin` → Tomcat 10.1.62, OpenJDK 17.0.21.1 |

```
$ docker version --format 'Engine {{.Server.Version}}'
Engine 29.10.0
$ docker compose version --short
5.6.0
```

## Diagrama de servicios

```
                         ┌──────────────── red "aplicacion" ────────────────┐
Navegador ─► 127.0.0.1:8081 ─► web (Apache) ─► php:9000 (PHP-FPM) ─┐        │
          └► 127.0.0.1:8082 ─► java (Tomcat /tornejos) ────────────┴─► db:3306 (MariaDB)
                         └──────────────────────────────────────────────────┘
                                                                     │
                                                          volumen "dades" (/var/lib/mysql)
Portainer: https://localhost:9443 (contenedor de administración, volumen portainer_data)
```

## Puertos, red y volumen

- **Puertos.** Solo se publican `127.0.0.1:8081 → web:80` y `127.0.0.1:8082 → java:8080`, y solo en loopback: desde otro equipo no se accede. PHP-FPM (9000) y MariaDB (3306) no se publican; solo se llega a ellos desde la red interna.
- **Red.** Compose crea la red `aea2-contenedores_aplicacion`. Dentro, cada contenedor se encuentra por el nombre del servicio: Apache envía los `.php` a `php:9000`, y PHP y Java se conectan a `db:3306`. `localhost` dentro de un contenedor es el propio contenedor, por eso no se usa.
- **Volumen.** Los datos de MariaDB viven en el volumen `aea2-contenedores_dades`, fuera del contenedor. `docker compose down` borra contenedores y red, pero no el volumen. Los scripts de `sql/` solo se ejecutan la primera vez, con el volumen vacío. Es independiente del MariaDB nativo (`/var/lib/mysql` del anfitrión).
- **Secretos.** Las tres contraseñas están en `contenedores/.env` (permisos 600, ignorado por Git) y Compose las pasa como variables de entorno.

## Menú por encargos

La web del contenedor reúne todos los encargos con un menú común:

| Menú | Encargo | Ruta |
|---|---|---|
| Inicio · Torneo · Actividades | 1 · Web estática | `/estatica/` |
| PHP | 2 · Web dinámica | `/dinamica/` |
| Base de datos | 3 · MariaDB | `/` |
| Gestión de torneos | 4 · Java y Tomcat | `http://127.0.0.1:8082/tornejos/` |
| Docker | 5 · Contenedores | `/docker.php` (muestra en vivo los contenedores que responden) |

## Pruebas

| Prueba | Resultado |
|---|---|
| Web estática en `aea2-apache` (bind mount de solo lectura) | Páginas, CSS y JS → 200; ruta inexistente → 404 |
| `docker compose up` de db, web y java | `db` healthy; PHP 200, Java 200, `resultats.php` 403 |
| Datos iniciales | Aina 3, Cris 1, Dani 1, Biel 0 |
| Victoria de B en la partida 3 (Aina / Cris) desde Java | Al recargar PHP, Cris 4 puntos y primero |
| `docker compose down` + `up -d` | El resultado se conserva |
| `docker compose stop db` | PHP y Java → 503; log de php: `getaddrinfo for db failed` |
| `docker compose start db` | Vuelve a healthy; PHP y Java → 200 con los datos intactos |
| Menú: las 6 páginas del sitio y Java | Todas → 200, con los 7 enlaces |

## Capturas

<!-- Añadir las capturas en docs/evidencias/Eric/capturas/ y enlazarlas aquí. Sin contraseñas ni .env. -->

1. Portal estático en `http://127.0.0.1:8081/` y detalle de `aea2-apache` en Portainer (imagen, estado, puertos).
2. Portainer → Containers: `web`, `php`, `db` y `java` en marcha (y `portainer`).
3. Portainer → Networks: `aea2-contenedores_aplicacion` con los cuatro servicios; Volumes: `aea2-contenedores_dades` asociado a `db`.
4. Logs de `web` después de visitar el portal (una petición y su código HTTP).
5. Resultado registrado desde Java, clasificación actualizada en PHP y el mismo resultado después de `down` + `up`.

## Incidencias y decisiones

- **Docker Desktop.** Con Docker Desktop instalado, el contexto activo pasaba a `desktop-linux`: `docker` dejaba de usar el Engine del sistema, daba error 500 y los contenedores aparecían "duplicados". Solución: `docker context use default` y trabajar solo con Docker Engine, como pide el encargo.
- **Choque de red con el instituto.** Al encender el proyecto dejaba de cargar `aulavirtual.iesthosicodina.cat`. El DNS del centro lo resuelve a una IP interna `172.18.x.x`, y Compose había creado la red `aplicacion` en `172.18.0.0/16`: `ip route get` con esa IP mostraba que el tráfico salía por el puente de Docker (`br-…`) en vez de por la tarjeta de red. Solución: fijar la red en `compose.yaml` a `10.254.100.0/24`; después, la ruta sale por `eno2` y el aula virtual responde (HTTP 200).
- **`.env` perdido.** Al borrar la carpeta de trabajo se perdió el `.env`. El volumen de datos se había inicializado con esas contraseñas, así que con un `.env` nuevo PHP y Java no podían entrar. Como solo tenía datos de prueba, se borró el volumen y se volvió a inicializar. Conclusión: el `.env` hay que guardarlo fuera de Git, pero no perderlo.
- **WAR de la rama 4 en Docker.** El `tornejos.war` de la etapa 4 solo acepta peticiones de `127.0.0.1`. En Docker llegan desde la red interna (`172.x`) y responde 403. Se usa el WAR del laboratorio, que es la misma aplicación con una sola diferencia en `index.jsp`: acepta la red de Docker si `tornejos.xml` define `labContainerAccess=true`.
