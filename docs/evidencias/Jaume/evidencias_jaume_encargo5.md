# Jaume · Encàrrec 5 · Punt de Joc en contenidors

Document d'evidències de l'encàrrec 5: engegar els quatre serveis del projecte (Apache, PHP-FPM, MariaDB i Tomcat) amb Docker Compose al meu ordinador, comprovar que funcionen i explicar com ho he fet. He seguit la part A de la guia del grup, [INSTALACION.md](../../INSTALACION.md).

---

## 1. El meu equip

| | |
| --- | --- |
| **Sistema operatiu** | Ubuntu 26.04.1 LTS |
| **Docker** | Docker Engine 29.10.1 (no Docker Desktop, context `default`) |
| **Compose** | v5.8.1 |
| **Projecte Compose** | `aea2-contenedores` (`contenedores/compose.yaml`) |

| Servei | Imatge | Versió que corre |
| --- | --- | --- |
| `web` | `httpd:2.4` | Apache 2.4.71 |
| `php` | `php:8.3-fpm` + `pdo_mysql` | PHP 8.3.37 |
| `db` | `mariadb:10.11` | MariaDB 10.11.20 |
| `java` | `tomcat:10.1-jdk17-temurin` | Tomcat 10.1.62 · OpenJDK 17.0.21.1 |

```bash
docker version --format 'Engine {{.Server.Version}}'
docker compose version
docker context show
docker compose exec -T web httpd -v
docker compose exec -T php php -r 'echo PHP_VERSION;'
docker compose exec -T db mariadb --version
docker compose exec -T java java -version
```

---

## 2. Com es connecten les peces

```
Navegador ─► 127.0.0.1:8081 ─► web (Apache) ─► php:9000 (PHP-FPM) ─┐
          └► 127.0.0.1:8082 ─► java (Tomcat /tornejos) ────────────┴─► db:3306 (MariaDB)
                         (xarxa interna "aplicacion")                     │
                                                              volum "dades" (/var/lib/mysql)
```

| Què | Com està fet | Per què |
| --- | --- | --- |
| **Ports** | Només `127.0.0.1:8081` (web) i `127.0.0.1:8082` (java) | Des d'un altre ordinador no s'hi pot entrar; MariaDB i PHP-FPM no es publiquen |
| **Xarxa** | `aea2-contenedores_aplicacion` | Els contenidors es troben pel nom del servei (`php`, `db`), no per `localhost` |
| **Volum** | `aea2-contenedores_dades` | Les dades de MariaDB sobreviuen si s'esborra el contenidor |
| **Contrasenyes** | `contenedores/.env` (permisos 600, fora de Git) | No es pugen al repositori |

---

## 3. Muntatge pas a pas

**Pas 1. Comprovar Docker**

Docker ja estava instal·lat. Comprovo que faig servir Docker Engine i no Docker Desktop:

```bash
docker context show
```

```
default
```

**Pas 2. Preparar les contrasenyes**

Des de l'arrel del repositori:

```bash
bash scripts/preparar-docker.sh
```

```
✅ contenedores/.env ya existe: se mantienen sus contraseñas (la base de datos se creó con ellas).
✅ compose.yaml correcto.
```

Si `.env` no existeix, l'script el crea amb tres contrasenyes aleatòries (`DB_ROOT_PASSWORD`, `PHP_DB_PASSWORD` i `JAVA_DB_PASSWORD`).

**Pas 3. Construir i engegar els quatre serveis**

```bash
cd contenedores
docker compose up --build -d
docker compose ps
```

```
NAME                       SERVICE   STATUS                    PORTS
aea2-contenedores-db-1     db        Up 10 minutes (healthy)   3306/tcp
aea2-contenedores-java-1   java      Up 10 minutes             127.0.0.1:8082->8080/tcp
aea2-contenedores-php-1    php       Up 10 minutes             9000/tcp
aea2-contenedores-web-1    web       Up 10 minutes             127.0.0.1:8081->80/tcp
```

La primera vegada que el volum està buit, MariaDB executa `sql/10-esquema.sql`, `sql/20-datos.sql` i `sql/30-permisos.sh`.

**Pas 4. Comprovar-ho tot**

```bash
cd ..
bash scripts/comprobar.sh
```

```
Docker (contenedores):
  ✅ Encargo 1 · Web estática → http://127.0.0.1:8081/estatica/index.html
  ✅ Encargo 2 · Web dinámica (PHP) → http://127.0.0.1:8081/dinamica/
  ✅ Encargo 3 · Base de datos → http://127.0.0.1:8081/
  ✅ Encargo 3 · resultats.php (403) → http://127.0.0.1:8081/resultats.php
  ✅ Encargo 4 · Gestión de torneos → http://127.0.0.1:8082/tornejos/
  ✅ Encargo 5 · Página Docker → http://127.0.0.1:8081/docker.php
```

**Pas 5. Obrir la web**

http://127.0.0.1:8081/ · des del menú s'arriba a tots els encàrrecs.

---

## 4. Comprovacions

| Comprovació | Què s'espera | Què obtinc | Estat |
| --- | --- | --- | --- |
| **Quatre serveis** | `Up`, i `db` healthy | Sí | Correcte |
| **Tots els encàrrecs** | `comprobar.sh` amb ✅ | 6 de 6 | Correcte |
| **Ports només en local** | 8081 i 8082 a 127.0.0.1 | Sí | Correcte |
| **Dades inicials** | Aina 3, Cris 1, Dani 1, Biel 0 | Igual | Correcte |
| **MariaDB aturat** | PHP i Java 503 | 503 i 503 | Correcte |
| **MariaDB de nou** | `healthy`, PHP i Java 200 | Sí | Correcte |

### 4.1 Ports

**Objectiu:** que només es pugui entrar des del meu ordinador.

```bash
ss -ltn | grep -E ':(8081|8082) '
```

```
LISTEN 0  4096  127.0.0.1:8081  0.0.0.0:*
LISTEN 0  4096  127.0.0.1:8082  0.0.0.0:*
```

**Conclusió:** els dos ports escolten a **127.0.0.1**. MariaDB (3306) i PHP-FPM (9000) del contenidor no apareixen perquè no es publiquen (el 3306 que hi ha a 127.0.0.1 és el MariaDB natiu de l'encàrrec 3).

### 4.2 Dades inicials

```bash
curl -s http://127.0.0.1:8081/ | sed -n '/class="clasificacion"/,/<\/table>/p' \
  | grep -o "<td>[^<]*</td>" | sed 's/<[^>]*>//g' | paste - - - - - - -
```

```
1  Aina  1  1  0  0  3
2  Cris  1  0  1  0  1
2  Dani  1  0  1  0  1
4  Biel  1  0  0  1  0
```

**Conclusió:** el portal del contenidor llegeix la base del contenidor `db`.

### 4.3 MariaDB aturat i recuperació

**Objectiu:** veure què passa si cau la base de dades i que es recupera sense perdre dades.

```bash
cd contenedores
docker compose stop db
curl -s -o /dev/null -w "php %{http_code}\n" http://127.0.0.1:8081/
curl -s -o /dev/null -w "java %{http_code}\n" http://127.0.0.1:8082/tornejos/
docker compose logs php | grep -i sqlstate | tail -1
docker compose start db
docker compose ps db
```

```
php 503
java 503
SQLSTATE[HY000] [2002] php_network_getaddresses: getaddrinfo for db failed: Temporary failure in name resolution
Up 12 seconds (healthy)
php 200
java 200
```

| | |
| --- | --- |
| **Què veig** | PHP i Java responen 503 |
| **Què diu el registre** | PHP no troba el nom `db` a la xarxa interna |
| **Per què** | Amb el contenidor aturat, el nom `db` no existeix |
| **Què faig** | `docker compose start db` |
| **Resultat** | `db` torna a estar healthy i PHP i Java tornen a 200 amb les mateixes dades |

---

## 5. Incidències

### 5.1 503 i `Access denied` després de perdre `.env`

| | |
| --- | --- |
| **Símptoma** | El portal (8081) i Java (8082) responien 503 |
| **Comprovació** | `docker compose logs php`: `Access denied for user 'portal_lectura'@'10.200.0.4'` |
| **Causa** | El volum `dades` s'havia creat amb les contrasenyes d'un `.env` antic que vaig esborrar. MariaDB només executa els scripts d'inicialització amb el volum buit, i per això els comptes continuaven amb les contrasenyes antigues |
| **Solució** | Començar de zero (secció «Empezar de cero» de la guia): `docker compose down -v` i `docker compose up --build -d` |
| **Nova prova** | `comprobar.sh` dona ✅ a tots els encàrrecs |

### 5.2 `no configuration file provided: not found`

| | |
| --- | --- |
| **Símptoma** | `docker compose start` respon `no configuration file provided: not found` |
| **Causa** | L'executava fora de la carpeta `contenedores/`, on és `compose.yaml` |
| **Solució** | `cd contenedores && docker compose start`, o `docker compose -f <ruta>/compose.yaml start` |

### 5.3 Portainer «timed out»

| | |
| --- | --- |
| **Símptoma** | https://localhost:9443 redirigeix a `timeout.html` (codi 307) |
| **Comprovació** | `docker logs portainer`: `the Portainer instance timed out for security purposes` |
| **Causa** | No vaig crear l'usuari administrador durant els primers 5 minuts |
| **Solució** | `docker restart portainer` i crear l'administrador de seguida |
| **Nova prova** | Pendent |

---

## 6. Ús diari

| Vull… | Comanda (des de `contenedores/`) |
| --- | --- |
| Engegar després de reiniciar el PC | `docker compose start` |
| Aturar | `docker compose stop` |
| Veure l'estat | `docker compose ps` |
| Veure errors | `docker compose logs web php db java` |
| Aplicar canvis al codi | `docker compose up --build -d` |

No faig servir `docker compose down -v` ni `docker system prune` si no vull perdre la base del contenidor.

---

## 7. Ús d'IA

He fet servir Claude (Claude Code) per diagnosticar les incidències i redactar aquest document. Prompt: *«solo quiero que funcione en este ordenador y que la documentación de evidencias explique paso a paso al usuario en cada encargo el proceso que he hecho para instalar cada encargo»*. He revisat les comandes i els resultats són els del meu ordinador.

---

## 8. Documentació consultada

| Tema | Enllaç |
| --- | --- |
| Docker Compose | https://docs.docker.com/compose/ |
| Imatge oficial de MariaDB (inicialització) | https://hub.docker.com/_/mariadb |
| Portainer CE | https://docs.portainer.io/start/install-ce/server/docker/linux |
| Guia del grup | [INSTALACION.md](../../INSTALACION.md) · [DOCKER.md](../../DOCKER.md) |
