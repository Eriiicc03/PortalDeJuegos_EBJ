# Intercambio AEA2 · Despliegue del proyecto de Òscar Rojas

**Estudiante:** Jaume Costa
**Módulo:** 0614 - Despliegue de aplicaciones
**Fecha:** 17 de diciembre de 2026
**Proyecto desplegado:** [Oskar2305/PuntDeJoc](https://github.com/Oskar2305/PuntDeJoc)
**Guía seguida:** `AEA2. Arquitectures Web_Oscar_Rojas.md`

Todo se ha hecho **en local**: no se ha hecho ningún commit ni se ha subido nada a GitHub.

> ❌ **ERROR: Òscar no tiene hecha la parte de Docker (sección 5 de su guía).** Su repositorio (única rama `main`) **no tiene** `compose.yaml`, `Dockerfile`, `.env.example`, scripts SQL ni el script `intalacioDockerCompose.sh` que nombra su guía. **No se puede hacer `docker compose`** con su entrega. Por eso el proyecto se ha desplegado **directamente en el sistema, sin Docker**: Apache + PHP-FPM + MariaDB + Tomcat (secciones 1-4 de su guía).

---

## 0. Preparación

### 0.1 Obtención de los ficheros

Se clona el repositorio de Òscar en la carpeta `oscar_PuntDeJoc/`:

```bash
git clone --depth 1 https://github.com/Oskar2305/PuntDeJoc.git oscar_PuntDeJoc
```

Contenido del repositorio:

| Ruta | Contenido |
|---|---|
| `index.html`, `activitats.html`, `torneig.html`, `style.css` | Web estática (encargo 1) |
| `public/activitats.php` | Portal PHP sin base de datos (encargo 2) |
| `public/index.php`, `public/resultats.php`, `public/style.css` | Portal PHP con MariaDB (encargo 3) |
| `src/funciones.php` | Funciones `h()`, `db()` y `classificacio()` |
| `webapps/tornejos.war` (y el código en `web/`) | Aplicación Java para Tomcat (encargo 4) |
| — | ❌ **No hay ningún fichero de Docker** (encargo 5) |

### 0.2 Estado del servidor

Apache 2.4, PHP 8.5-FPM (`php8.5-fpm.conf` activado), MariaDB y Tomcat 10 con Java 21 ya estaban instalados y configurados de mis encargos. Por eso no se repiten:

- los `apt install` (pasos 1.2, 2.2, 3.2 y 4.2),
- `a2enconf php8.5-fpm` y `a2enmod proxy_fcgi setenvif` (pasos 2.2-2.5),
- la creación de usuarios, permisos y base de datos en MariaDB (pasos 3.3-3.5 y 4.3-4.4): la base `puntdejoc` ya existía con sus tablas y datos,
- la configuración de Tomcat (pasos 4.5-4.7): `tornejos.xml` ya tenía la conexión a MariaDB y el conector escucha en `127.0.0.1:8080`.

**Cuentas de MariaDB que se usan** (las mías, no las de la guía de Òscar):

| Aplicación | Cuenta de Òscar en su guía | Cuenta que se usa en mi servidor | Dónde está configurada |
|---|---|---|---|
| PHP | `usuariPHP` | `puntdejoc` | Variables `DB_*` del pool de PHP-FPM `/etc/php/8.5/fpm/pool.d/zz-puntdejoc.conf` |
| Java | `usuariTomcat` | `tornejos` (`SELECT` + `UPDATE (resultat)` sobre `partides`) | `/etc/tomcat10/Catalina/localhost/tornejos.xml` |

Funciona sin cambios porque el `src/funciones.php` de Òscar es **idéntico** al mío: la función `db()` lee las variables `DB_HOST`, `DB_USER` y `DB_PASSWORD` que pasa PHP-FPM.

Comprobación:

```bash
systemctl is-active apache2 php8.5-fpm mariadb tomcat10      # active ×4
ls /etc/apache2/conf-enabled/ | grep php                     # php8.5-fpm.conf
apache2ctl -M | grep -E 'proxy_fcgi|setenvif'                # los dos módulos cargados
ss -ltn | grep 8080                                          # Tomcat en 127.0.0.1:8080
diff /var/www/src/funciones.php oscar_PuntDeJoc/src/funciones.php   # sin diferencias
```

---

## 1-4. Despliegue directo (sin Docker)

Se hace con el script `desplegar_oscar_nativo.sh` (en `PorjectePuntJoc/`, fuera del repositorio git), que pide la contraseña de `sudo` y hace todos los pasos de este apartado:

```bash
bash desplegar_oscar_nativo.sh
```

Los comandos de los pasos siguientes son los que ejecuta el script. Las rutas relativas son de la carpeta del repositorio de Òscar:

```bash
cd oscar_PuntDeJoc
```

### Paso 1. Copia de seguridad de mi versión

```bash
sudo install -d -m 755 /var/www/copia-antes-oscar-20261217-172440
sudo cp -a /var/www/html /var/www/copia-antes-oscar-20261217-172440/html
sudo cp -a /var/lib/tomcat10/webapps/tornejos.war /var/www/copia-antes-oscar-20261217-172440/
```

### Pasos 1.4, 2.6 y 3.6. Despliegue de la web en `/var/www/html`

Se respeta la estructura de Òscar: HTML estático en la raíz, PHP en `public/` y `src/` al lado de `public/`.

```bash
sudo rm -rf /var/www/html
sudo install -d -m 755 /var/www/html /var/www/html/public /var/www/html/src
sudo cp index.html activitats.html torneig.html style.css /var/www/html/
sudo cp public/*.php public/style.css /var/www/html/public/
sudo cp src/funciones.php /var/www/html/src/
sudo chown -R root:root /var/www/html
sudo chgrp www-data /var/www/html/src
sudo find /var/www/html -type f -exec chmod 644 {} +
sudo systemctl reload apache2
```

### Pasos 4.8-4.9. Despliegue del WAR en Tomcat

```bash
sudo systemctl stop tomcat10
sudo rm -rf /var/lib/tomcat10/webapps/tornejos
sudo cp webapps/tornejos.war /var/lib/tomcat10/webapps/tornejos.war
sudo chown tomcat:tomcat /var/lib/tomcat10/webapps/tornejos.war
sudo systemctl start tomcat10
systemctl is-active tomcat10   # → active
```

### Verificación (pasos 1.5, 2.7, 3.8 y 4.10)

Las webs (encargos 1-3) las sirve Apache en el puerto por defecto (80), así que **se abren sin indicar ningún puerto**. Tomcat (encargo 4) usa su propio puerto, el **8080**.

El menú de las páginas se deja **tal como lo tiene Òscar**, con la pestaña "05 - Docker":

```html
<a href="index.html">01 - Inicio</a>
<a href="activitats.html">01 - Actividades</a>
<a href="torneig.html">01 - Torneo</a>
<a href="public/activitats.php">02 - PHP</a>
<a href="public/index.php">03 - BDD</a>
<a href="http://127.0.0.1:8080/tornejos/">04 - Java</a>
<a href="http://127.0.0.1:8081/">05 - Docker</a>   <!-- ❌ no funciona: no hay Docker en su repositorio -->
```

| Encargo | URL | Respuesta | Contenido |
|:-:|---|:-:|---|
| 1 | `http://localhost/` | 200 | Inicio de Òscar ("Punto de Juego") |
| 1 | `http://localhost/activitats.html` | 200 | Actividades (estática) |
| 1 | `http://localhost/torneig.html` | 200 | Torneo (estática) |
| 2 | `http://localhost/public/activitats.php` | 200 | Actividades generadas con PHP |
| 3 | `http://localhost/public/index.php` | 200 | Actividades y clasificación leídas de MariaDB (Cris 4, Aina 3, Dani 1, Biel 0) |
| 3 | `http://localhost/public/resultats.php` | 403 | "Escritura desactivada" (ver la incidencia 4) |
| 4 | `http://127.0.0.1:8080/tornejos/` | 200 | Gestión de torneos de Òscar · Java 21.0.13.1 |
| 5 | `http://127.0.0.1:8081/` (pestaña "05 - Docker") | ❌ Sin respuesta | **No desplegado: no hay ficheros de Docker en el repositorio de Òscar** |

---

## 5. Despliegue en contenedores (Docker y Compose)

❌ **NO REALIZADO: Òscar no lo tiene hecho.**

Su guía explica los pasos (`cp .env.example .env`, `docker compose config --quiet`, `docker compose up --build -d db/web/java`), pero en su repositorio faltan todos los ficheros necesarios:

| Fichero que pide su guía | ¿Está en el repo? |
|---|:-:|
| `intalacioDockerCompose.sh` (paso 5.1.1) | ❌ No |
| Carpeta `estatica/` (paso 5.1.4) | ❌ No (los HTML están en la raíz) |
| `.env.example` (paso 5.2.6) | ❌ No |
| `compose.yaml` (pasos 5.2.7-5.2.8) | ❌ No |
| Dockerfiles de `web`, `php`, `db` y `java` | ❌ No |
| Scripts SQL para crear la base de datos en el contenedor | ❌ No |

Sin estos ficheros, `docker compose config` y `docker compose up` no se pueden ejecutar. **Por eso el proyecto se ha desplegado directamente en el sistema, sin Docker.**

---

## Tabla de incidencias

| # | Encargo | Servicio | ¿Funciona? | Problema | Solución |
|:-:|:-:|:-:|:-:|---|---|
| 1 | **5** | **Docker Compose** | ❌ **No (no lo tiene hecho)** | **El repositorio no tiene ningún fichero de Docker**: ni `compose.yaml`, ni Dockerfiles, ni `.env.example`, ni SQL, ni el script de instalación (que además la guía nombra de dos maneras: `intalacioDockerCompose.sh` / `intalacionDockerCompose.sh`). | **Ninguna por su parte.** Se despliega directamente en el sistema, sin Docker. Òscar tiene que subir estos ficheros al repositorio. |
| 2 | 1-3 | Apache | Sí, después de arreglarlo | `http://localhost` seguía mostrando mi proyecto: `/var/www/html` tenía mis ficheros, con el PHP en la raíz, el estático en `estatica/` y `src/` en `/var/www/src`. Los enlaces de Òscar (`public/index.php`, `../index.html`) y su `require __DIR__.'/../src/funciones.php'` esperan otra estructura. | Vaciar `/var/www/html` (con copia previa) y desplegar con su estructura: estático en la raíz, PHP en `public/` y `src/` en `/var/www/html/src/`. |
| 3 | 4 | Tomcat | Sí | Tomcat tenía desplegada la carpeta `webapps/tornejos/` de mi WAR. Si solo se sustituye el `.war`, puede seguir sirviendo la versión anterior. | Parar Tomcat, borrar `webapps/tornejos/` y copiar su WAR antes de arrancarlo. |
| 4 | 3 | PHP | Sí (por diseño) | `public/resultats.php` responde **403** "Escritura desactivada". | No es un fallo: su código solo permite escribir con `ALLOW_LAB_WRITE=1`, y mi pool de PHP-FPM (`zz-puntdejoc.conf`) tiene `env[ALLOW_LAB_WRITE] = 0`. Además, la cuenta `puntdejoc` solo tiene `SELECT`. Los resultados se registran desde la aplicación Java (cuenta `tornejos`, con `UPDATE (resultat)`). |
| 5 | 5 | Navegación | ❌ **No** | La pestaña "05 - Docker" del menú de las 5 páginas (`index.html`, `activitats.html`, `torneig.html`, `public/index.php`, `public/activitats.php`) apunta a `http://127.0.0.1:8081/`, pero **no responde porque en el repositorio de Òscar no hay Docker**: no hay `compose.yaml`, Dockerfiles ni `.env.example` para levantar los contenedores (ver la incidencia 1). | Ninguna. La pestaña se deja como la tiene Òscar, pero no lleva a ninguna parte hasta que suba los ficheros de Docker. |
| 6 | 3 | PHP | Sí | `public/index.php` declara `$host`, `$user = 'usuariPHP'`, `$pass`, `$dsn` y `$opciones` (paso 3.7 de su guía), pero **no los usa**: la conexión se hace con `db()` de `funciones.php`, que lee las variables `DB_*` de PHP-FPM. | Ninguna. Funciona, pero es código que sobra y confunde: cambiar el usuario en `index.php` no tiene ningún efecto. En mi servidor se conecta con la cuenta `puntdejoc` del pool `zz-puntdejoc.conf`. |
| 7 | 3-4 | MariaDB | Sí | Su guía crea las cuentas `usuariPHP` y `usuariTomcat` con `GRANT ALL PRIVILEGES`. En su tabla de incidencias dice que el `try/catch` saltaba hasta dar permisos al usuario de PHP. | En mi servidor no pasa: se usan mis cuentas `puntdejoc` (PHP) y `tornejos` (Java), que ya tenían permisos. Además, son más seguras que `GRANT ALL`: `puntdejoc` solo tiene `SELECT` y `tornejos` solo `SELECT` + `UPDATE (resultat)`. |

---

## Cómo volver a mi versión

```bash
sudo rm -rf /var/www/html
sudo cp -a /var/www/copia-antes-oscar-20261217-172440/html /var/www/html
sudo systemctl stop tomcat10
sudo rm -rf /var/lib/tomcat10/webapps/tornejos
sudo cp /var/www/copia-antes-oscar-20261217-172440/tornejos.war /var/lib/tomcat10/webapps/
sudo chown tomcat:tomcat /var/lib/tomcat10/webapps/tornejos.war
sudo systemctl start tomcat10
```
