# Punto de Juego · Portal de juegos

Portal de la asociación Punto de Juego (DAW2 · AEA2): actividades, inscripciones, rondas y clasificación de un torneo de juegos de mesa. Cada encargo añade una capa: web estática → PHP → MariaDB → Java con Tomcat → contenedores Docker.

> **¿Quieres instalarlo?** Sigue la [guía de instalación](docs/INSTALACION.md) (Ubuntu, Lubuntu y Fedora). Con Docker son cinco pasos.

## Estado de los encargos

Leyenda: ✅ funciona · ⚠️ funciona con limitaciones · ❌ no funciona · — no aplica

| Encargo | Qué es | Dónde verlo | Docker | Nativo | Qué no funciona / notas |
|---|---|---|---|---|---|
| **1 · Web estática** | HTML, CSS y JavaScript | Menú **Inicio · Torneo · Actividades** → `http://127.0.0.1:8081/estatica/` | ✅ | ⚠️ | En nativo ya no está publicada (se sustituyó por el encargo 3); el código está en la etiqueta `v1-estatica`. En la prueba con `aea2-apache` solo responden los tres enlaces del encargo 1 |
| **2 · Web dinámica (PHP)** | PHP genera la página con datos en arrays | Menú **PHP** → `http://127.0.0.1:8081/dinamica/` | ✅ | ⚠️ | En nativo se sustituyó por el encargo 3; el código está en la rama `eric/aea2-php` |
| **3 · Base de datos** | El portal lee actividades y partidas de MariaDB con PDO | Menú **Base de datos** → `http://127.0.0.1:8081/` · nativo `http://localhost/` | ✅ | ✅ | `resultats.php` está **desactivado a propósito** (403): los resultados se registran desde Java. En nativo hay que tener Apache y MariaDB encendidos |
| **4 · Gestión de torneos** | Aplicación Java en Tomcat que registra resultados | Menú **Gestión de torneos** → `http://127.0.0.1:8082/tornejos/` · nativo `http://127.0.0.1:8080/tornejos/` | ✅ | ✅ | La aplicación Java **no lleva el menú** (es un WAR ya compilado). En Docker se usa el WAR del laboratorio: el de la rama 4 da 403 dentro de un contenedor |
| **5 · Contenedores** | Los cuatro servicios en Docker Compose + Portainer | Menú **Docker** → `http://127.0.0.1:8081/docker.php` · Portainer `https://localhost:9443` | ✅ | — | Faltan las **capturas de pantalla** de las evidencias. Portainer se bloquea si no creas el admin en 5 minutos |

### Probado en

| Sistema | Docker | Nativo |
|---|---|---|
| Ubuntu 26.04 | ✅ probado (Docker Engine 29.10.0, Compose 5.6.0) | ✅ probado en los encargos 3 y 4 |
| Lubuntu | ⚠️ no probado; mismos paquetes y comandos que Ubuntu | ⚠️ no probado; mismos comandos que Ubuntu |
| Fedora | ⚠️ no probado; comandos documentados | ⚠️ no probado; comandos documentados (SELinux incluido) |

Para comprobar en tu equipo qué funciona: `bash scripts/comprobar.sh`.

## Inicio rápido (Docker)

Con Docker ya instalado ([paso 1 de la guía](docs/INSTALACION.md#paso-1--instalar-docker-git-y-curl)):

```bash
git clone https://github.com/Eriiicc03/PortalDeJuegos_EBJ.git
cd PortalDeJuegos_EBJ && git switch eric/aea5-docker
bash scripts/preparar-docker.sh              # crea las contraseñas (.env)
cd contenedores && docker compose up --build -d
```

Abre **http://127.0.0.1:8081/**: desde el menú llegas a todos los encargos.

## Qué hay en cada carpeta

```
PortalDeJuegos_EBJ/
├── README.md                 ← estás aquí: estado y resumen
├── docs/
│   ├── INSTALACION.md        ← guía paso a paso (Ubuntu, Lubuntu, Fedora) y problemas frecuentes
│   ├── DOCKER.md             ← cómo funciona el despliegue en contenedores
│   ├── BASE-DE-DATOS.md      ← modelo de datos, permisos y pruebas del encargo 3
│   ├── material/             ← material de apoyo del profesor (encargos 3 y 5)
│   └── evidencias/           ← evidencias individuales de cada integrante
├── contenedores/             ← ENCARGO 5: todo lo de Docker
│   ├── compose.yaml          ←   los cuatro servicios
│   ├── .env.example          ←   plantilla de contraseñas (el .env real no se sube)
│   ├── estatica/             ←   encargo 1 (con el menú común)
│   ├── php/public/           ←   encargos 2 (dinamica/), 3 (index.php) y 5 (docker.php) + menu.php
│   ├── java/                 ←   encargo 4 (WAR del laboratorio y tornejos.xml)
│   ├── sql/                  ←   inicialización de la base del contenedor
│   └── web/, db/, Dockerfile ←   cómo se construye cada imagen
├── public/, src/             ← encargo 3 en nativo (portal PHP y conexión PDO)
├── sql/                      ← encargo 3 en nativo (creación, carga, cuentas y pruebas)
├── java/                     ← encargo 4 en nativo (WAR y plantilla JNDI)
└── scripts/
    ├── preparar-docker.sh    ← crea contenedores/.env y valida
    ├── comprobar.sh          ← dice con ✅/❌ qué responde
    └── instalar.sh           ← instalación nativa del encargo 3 (Ubuntu/Lubuntu)
```

## Versiones

| Encargo | Dónde está el código |
|---|---|
| 1 · Web estática | etiqueta `v1-estatica` y `contenedores/estatica/` |
| 2 · PHP sin base de datos | rama `eric/aea2-php` y `contenedores/php/public/dinamica/` |
| 3 · PHP + MariaDB | rama `eric/aea3-bdd` |
| 4 · Java + Tomcat | rama `eric/aea4-java`; `java/tornejos.war`, sha256 `9777a16281051ab6a289939abd364edc2583544c3c26edb9571a4407e30db336` (MariaDB Connector/J 3.5.11 incluido) |
| 5 · Contenedores | rama `eric/aea5-docker`, carpeta `contenedores/` |

## Seguridad

- Las contraseñas no se guardan en Git: `contenedores/.env`, `tornejos.xml` real y la configuración de PHP-FPM están fuera del repositorio.
- Cada aplicación usa su propia cuenta con los permisos mínimos: PHP solo puede leer (`SELECT`) y Java solo puede cambiar el resultado de una partida.
- Todos los puertos se publican solo en `127.0.0.1`: el proyecto no es accesible desde otros equipos.

## Evidencias

- Eric: [PHP + MariaDB](docs/evidencias/Eric/eric.md) · [Java + Tomcat](docs/evidencias/Eric/eric-java.md) · [Contenedores](docs/evidencias/Eric/eric-docker.md)
- Jaume: [Web estática](docs/evidencias/Jaume/evidencias_jaume_encargo1.md) · [PHP](docs/evidencias/Jaume/evidencias_jaume_encargo2.md) · [PHP + MariaDB](docs/evidencias/Jaume/evidencias_jaume_encargo3.md) · [Java + Tomcat](docs/evidencias/Jaume/evidencias_jaume_encargo4.md) · [Contenedores](docs/evidencias/Jaume/evidencias_jaume_encargo5.md)
