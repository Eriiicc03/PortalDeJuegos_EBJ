# Guía de instalación · Punto de Juego

Paso a paso para **Ubuntu**, **Lubuntu** y **Fedora**. Lubuntu es Ubuntu con otro escritorio: usa exactamente los mismos comandos que Ubuntu (la terminal se llama QTerminal).

**Índice**

- [Qué instalación elegir](#qué-instalación-elegir)
- [A. Instalación con Docker (recomendada)](#a-instalación-con-docker-recomendada)
- [B. Instalación nativa (sin Docker)](#b-instalación-nativa-sin-docker)
- [Uso diario](#uso-diario)
- [Problemas frecuentes](#problemas-frecuentes)
- [Empezar de cero](#empezar-de-cero)

> **Cómo leer esta guía.** Los bloques de código se copian y se pegan en una terminal (`Ctrl+Alt+T` en Ubuntu y Lubuntu; «Terminal» en Fedora). Cuando un paso cambia según el sistema, hay una tabla con una columna para cada uno. `sudo` pide tu contraseña.

## Qué instalación elegir

| | A. Docker (recomendada) | B. Nativa |
|---|---|---|
| Qué obtienes | **Todos los encargos** (1 a 5) con el menú común | Encargos 3 y 4 (portal PHP con MariaDB y Tomcat) |
| Pasos | 5, iguales en los tres sistemas | Muchos, distintos en cada sistema |
| Toca tu sistema | No: todo queda dentro de los contenedores | Sí: instala Apache, PHP, MariaDB y Tomcat |
| Probada en | Ubuntu 26.04 | Ubuntu 26.04 |

---

## A. Instalación con Docker (recomendada)

### Paso 1 · Instalar Docker, Git y curl

| Ubuntu / Lubuntu | Fedora (41 o superior) |
|---|---|
| `sudo apt update`<br>`sudo apt install -y docker.io docker-compose-v2 git curl` | `sudo dnf -y install dnf-plugins-core git curl`<br>`sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo`<br>`sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin` |

Después, en los tres sistemas:

```bash
sudo systemctl enable --now docker   # arranca Docker y lo deja activado al encender el PC
sudo usermod -aG docker $USER        # para usar docker sin sudo
```

**Cierra sesión y vuelve a entrar** (o reinicia) para que se aplique el grupo. Comprueba:

```bash
docker run --rm hello-world          # debe decir «Hello from Docker!»
docker compose version               # debe mostrar una versión
```

> Si prefieres no añadirte al grupo `docker` (equivale a permisos de administrador), salta el `usermod` y pon `sudo` delante de cada `docker` de esta guía.
>
> **No uses Docker Desktop.** Si lo tienes instalado, cambia el comando `docker` a otro motor y los contenedores «desaparecen». Ver [Problemas frecuentes](#problemas-frecuentes).

### Paso 2 · Descargar el proyecto

La versión entregable está en la rama **`eric/master`**:

```bash
cd ~
git clone -b eric/master https://github.com/Eriiicc03/PortalDeJuegos_EBJ.git
cd PortalDeJuegos_EBJ
```

> Si el repositorio es privado, GitHub te pedirá usuario y un *token* en lugar de la contraseña (o pide al propietario que te añada como colaborador). Sin Git, también puedes descargarlo en GitHub: rama `eric/master` → **Code** → **Download ZIP**, y descomprimirlo.

### Paso 3 · Preparar la configuración

```bash
bash scripts/preparar-docker.sh
```

Crea `contenedores/.env` con tres contraseñas aleatorias y comprueba que todo está bien. Debe terminar con `✅ compose.yaml correcto.`

> **No borres `contenedores/.env`.** La base de datos se crea con esas contraseñas: si lo pierdes, tendrás que empezar de cero (ver [Empezar de cero](#empezar-de-cero)).

### Paso 4 · Construir y encender los contenedores

```bash
cd contenedores
docker compose up --build -d
```

La primera vez tarda unos minutos (descarga las imágenes). Al terminar:

```bash
docker compose ps
```

Tienen que salir cuatro servicios en `Up`, y `db` con `(healthy)`.

### Paso 5 · Comprobar y abrir

```bash
cd ..
bash scripts/comprobar.sh
```

La parte «Docker» tiene que salir toda con ✅ (Portainer saldrá ❌ hasta que hagas el paso 6). Abre en el navegador:

| Qué | URL |
|---|---|
| **Web con el menú de todos los encargos** | http://127.0.0.1:8081/ |
| Gestión de torneos (Java) | http://127.0.0.1:8082/tornejos/ |

### Paso 6 (opcional) · Portainer, el panel visual

```bash
docker volume create portainer_data
docker run -d -p 127.0.0.1:9443:9443 --name portainer --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock -v portainer_data:/data portainer/portainer-ce:lts
```

Abre **https://localhost:9443** (acepta el aviso del certificado) y **crea el usuario admin en menos de 5 minutos**. Si te pide un *setup token*:

```bash
docker logs portainer 2>&1 | grep setup_token
```

Si se pasa el tiempo: `docker restart portainer` y vuelve a intentarlo.

### Paso 7 (opcional) · Prueba de la web estática del encargo 1

```bash
cd contenedores
docker compose stop web                  # libera el puerto 8081
```

| Ubuntu / Lubuntu | Fedora (SELinux necesita `:Z` para leer la carpeta) |
|---|---|
| `docker run -d --name aea2-apache -p 127.0.0.1:8081:80 -v "$(pwd)/estatica":/usr/local/apache2/htdocs:ro httpd:2.4` | `docker run -d --name aea2-apache -p 127.0.0.1:8081:80 -v "$(pwd)/estatica":/usr/local/apache2/htdocs:ro,Z httpd:2.4` |

Abre http://127.0.0.1:8081/. Para volver al portal completo:

```bash
docker stop aea2-apache
docker compose start web
```

---

## B. Instalación nativa (sin Docker)

Instala los servicios directamente en el sistema. Solo incluye los encargos 3 y 4; el menú con todos los encargos solo está en la versión Docker.

### Ubuntu / Lubuntu (probada)

**1. Paquetes**

```bash
sudo apt update
sudo apt install -y apache2 php-fpm php-mysql mariadb-server openjdk-21-jdk-headless tomcat10 git curl
sudo a2enmod proxy_fcgi setenvif
sudo a2enconf "php$(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;')-fpm"
sudo systemctl enable --now apache2 mariadb tomcat10
sudo systemctl reload apache2
```

**2. Portal PHP + MariaDB (encargo 3).** Desde la carpeta del proyecto:

```bash
bash scripts/instalar.sh
```

Crea la base y la carga, te pide una contraseña para la cuenta web `puntdejoc`, configura PHP-FPM y copia el portal en `/var/www/html`. Abre **http://localhost/**.

**3. Gestión de torneos (encargo 4)**

```bash
# Tomcat solo en local: añade address="127.0.0.1" al <Connector port="8080" ...>
sudo nano /etc/tomcat10/server.xml

# Cuenta de Java: cambia CAMBIAR por una contraseña tuya y ejecuta
nano sql/07-cuenta-java.sql
sudo mariadb < sql/07-cuenta-java.sql

# Conexión a la base: pon la misma contraseña en lugar de CAMBIAR
sudo cp java/tornejos.xml.example /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo nano /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo chown root:tomcat /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo chmod 640 /etc/tomcat10/Catalina/localhost/tornejos.xml

# Desplegar la aplicación
sudo cp java/tornejos.war /var/lib/tomcat10/webapps/
sudo systemctl restart tomcat10
```

Abre **http://127.0.0.1:8080/tornejos/**. No subas a Git la contraseña de `sql/07-cuenta-java.sql` (vuelve a poner `CAMBIAR` después).

### Fedora (comandos documentados, no probados)

Fedora usa otros nombres de paquetes y rutas, y tiene SELinux activado. `scripts/instalar.sh` es solo para Ubuntu/Lubuntu: aquí se hace a mano.

| | Ubuntu / Lubuntu | Fedora |
|---|---|---|
| Apache | `apache2` | `httpd` |
| Configuración de PHP-FPM | `/etc/php/<versión>/fpm/pool.d/` | `/etc/php-fpm.d/` |
| Tomcat | `tomcat10`, `/etc/tomcat10/`, `/var/lib/tomcat10/webapps/` | `tomcat`, `/etc/tomcat/`, `/var/lib/tomcat/webapps/` |

**1. Paquetes**

```bash
sudo dnf install -y httpd php-fpm php-mysqlnd mariadb-server java-21-openjdk-headless tomcat git curl
sudo systemctl enable --now httpd php-fpm mariadb tomcat
sudo setsebool -P httpd_can_network_connect_db 1     # SELinux: deja que PHP hable con MariaDB
dnf info tomcat | grep -i version                     # tiene que ser 10.1; si es 9, usa Docker
```

**2. Portal PHP + MariaDB (encargo 3).** Desde la carpeta del proyecto:

```bash
sudo mariadb < sql/01-creacion.sql
sudo mariadb < sql/02-carga.sql
read -rsp "Contraseña para la cuenta web puntdejoc: " PW; echo
sudo mariadb -e "SET @pw='$PW'; SOURCE sql/03-cuenta.sql;"

sudo tee /etc/php-fpm.d/zz-puntdejoc.conf >/dev/null <<EOF
[www]
env[DB_HOST] = localhost
env[DB_PORT] = 3306
env[DB_USER] = puntdejoc
env[DB_PASSWORD] = "$PW"
env[ALLOW_LAB_WRITE] = 0
EOF
unset PW
sudo chmod 600 /etc/php-fpm.d/zz-puntdejoc.conf
sudo systemctl restart php-fpm

sudo install -d -m 755 /var/www/src
sudo install -m 644 src/funciones.php /var/www/src/
sudo install -m 644 public/index.php public/resultats.php /var/www/html/
sudo restorecon -Rv /var/www                          # SELinux: etiqueta los archivos nuevos
```

Abre **http://localhost/**.

**3. Gestión de torneos (encargo 4):** igual que en Ubuntu, cambiando `tomcat10` por `tomcat` en las rutas y en `systemctl` (`/etc/tomcat/server.xml`, `/etc/tomcat/Catalina/localhost/tornejos.xml`, `/var/lib/tomcat/webapps/`). Crea antes la carpeta de configuración: `sudo mkdir -p /etc/tomcat/Catalina/localhost`.

---

## Uso diario

Todo desde la carpeta `contenedores/` del proyecto.

| Quiero… | Comando | En Portainer |
|---|---|---|
| Encender (después de reiniciar el PC) | `docker compose start` | Containers → marcar los 4 → **Start** (primero `db`) |
| Apagar | `docker compose stop` | Containers → marcar → **Stop** |
| Ver si están encendidos | `docker compose ps` | Containers → columna **State** |
| Ver errores | `docker compose logs web php db java` | Contenedor → **Logs** |
| Aplicar cambios en el código | `docker compose up --build -d` | — |
| Entrar en un contenedor | `docker compose exec web bash` | Contenedor → **Console** |
| Comprobarlo todo | `bash ../scripts/comprobar.sh` | — |

Portainer arranca solo al encender el PC; los cuatro contenedores del proyecto, no.

> ⚠️ **Nunca** uses `docker compose down -v` ni `docker system prune`: borran la base de datos.

## Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `service "db" has no container to start`, o salen otros contenedores, o aparece «Gordon / docker ai» | El comando `docker` está usando **Docker Desktop** | `docker context use default`. Para que no vuelva a pasar: desinstálalo (`sudo apt remove docker-desktop` / `sudo dnf remove docker-desktop`) |
| Al construir: `error getting credentials ... docker-credential-desktop: executable file not found` | Docker Desktop dejó `"credsStore": "desktop"` en `~/.docker/config.json` | `cp ~/.docker/config.json ~/.docker/config.json.bak` y luego `sed -i '/"credsStore": "desktop",/d' ~/.docker/config.json` |
| Con Docker encendido, **no carga el aula virtual** (`aulavirtual.iesthosicodina.cat`) u otra web del instituto | La web usa una IP interna del rango `172.16.0.0/12` y una red de Docker en `172.16.0.0/12` «se la queda» | El proyecto ya usa `10.254.100.0/24`. Para que ninguna red de Docker vuelva a chocar, ver [Red del instituto](#red-del-instituto-aula-virtual) |
| `permission denied ... docker.sock` | Tu usuario no está en el grupo `docker` | `sudo usermod -aG docker $USER` y cierra sesión, o usa `sudo docker ...` |
| `Cannot connect to the Docker daemon` | Docker está parado | `sudo systemctl start docker` |
| `port is already allocated` / `address already in use` | Otro programa usa el 8081, 8082 o 9443 (a menudo `aea2-apache`) | `docker stop aea2-apache`; para ver quién lo usa: `sudo ss -ltnp \| grep 8081` |
| Portainer: «Your Portainer instance timed out» | Pasaron 5 minutos sin crear el admin | `docker restart portainer` y créalo enseguida |
| El portal dice «No se puede consultar la base de datos» (503) | `db` parado o todavía arrancando | `docker compose ps`; si no está `healthy`, `docker compose start db` y espera unos segundos |
| 503 o `Access denied` después de perder o cambiar `.env` | La base se creó con las contraseñas antiguas | [Empezar de cero](#empezar-de-cero) |
| Java da **403 Forbidden** en Docker | Se está usando el WAR de la rama 4 | Usa `contenedores/java/tornejos.war` (ver [DOCKER.md](DOCKER.md#war-de-java-por-qué-no-es-el-de-la-rama-4)) |
| Fedora: `aea2-apache` da 403 | SELinux no deja leer la carpeta | Usa el comando con `:Z` del paso 7 |
| `curl: orden no encontrada` | Falta curl | `sudo apt install curl` / `sudo dnf install curl` |

## Red del instituto (aula virtual)

Docker crea sus redes, por defecto, en `172.17.0.0/16`, `172.18.0.0/16`, etc. En la red del instituto, **`aulavirtual.iesthosicodina.cat` usa una IP interna de ese rango**: si Docker crea una red en ese rango, el PC envía ese tráfico a Docker y el aula virtual deja de cargar.

- **Este proyecto ya lo evita:** `contenedores/compose.yaml` fija su red en `10.254.100.0/24`.
- **Para que tampoco choquen otras redes de Docker** (la de Portainer y las de otros proyectos), configura los rangos de Docker una sola vez:

| Docker instalado con apt o dnf | Docker instalado con snap (Ubuntu) |
|---|---|
| Archivo `/etc/docker/daemon.json` | Archivo `/var/snap/docker/current/config/daemon.json` |
| Reiniciar: `sudo systemctl restart docker` | Reiniciar: `sudo snap restart docker` |

Contenido del archivo (si ya tiene otras opciones, añade estas dos):

```json
{
    "bip": "10.254.0.1/24",
    "default-address-pools": [{ "base": "10.254.0.0/16", "size": 24 }]
}
```

Después, para que las redes se vuelvan a crear con los rangos nuevos:

```bash
cd contenedores
docker compose down && docker compose up -d      # los datos se conservan
```

Para comprobarlo: `ip route get $(getent hosts aulavirtual.iesthosicodina.cat | cut -d" " -f1)` tiene que salir por tu tarjeta de red (por ejemplo `dev eno2`), no por `docker0` ni por `br-…`.

## Empezar de cero

Borra los contenedores **y los datos** del proyecto y los vuelve a crear con los datos iniciales:

```bash
cd contenedores
docker compose down -v               # ⚠️ borra la base de datos del contenedor
rm .env
cd ..
bash scripts/preparar-docker.sh
cd contenedores && docker compose up --build -d
```
