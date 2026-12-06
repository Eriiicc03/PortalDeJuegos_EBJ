# Jaume · Encàrrec 1 · Web estàtica de Punt de Joc

Document d'evidències de l'encàrrec 1: servir la web estàtica (HTML, CSS i JavaScript) amb Apache al meu ordinador i comprovar que funciona.

> Ara mateix la web estàtica es prova dins d'un contenidor d'Apache (pas 7 de [INSTALACION.md](../../INSTALACION.md)). A la instal·lació nativa, `/var/www/html` el fa servir el portal de l'encàrrec 3.

---

## 1. El meu equip

| | |
| --- | --- |
| **Sistema operatiu** | Ubuntu 26.04.1 LTS |
| **Servidor web** | Apache 2.4.71 (imatge `httpd:2.4`) |
| **Docker** | Docker Engine 29.10.1 · Compose v5.8.1 |
| **Carpeta de la web** | `contenedores/estatica/` del repositori |
| **Adreça per provar** | http://127.0.0.1:8081/ |

```bash
lsb_release -ds
docker version --format 'Engine {{.Server.Version}}'
docker compose version
```

```
Ubuntu 26.04.1 LTS
Engine 29.10.1
Docker Compose version v5.8.1
```

---

## 2. Què forma la web

| Fitxer | Què és |
| --- | --- |
| `index.html` | Portada: presentació de l'associació i el dau |
| `torneig.html` | Lliga de demostració: participants, rondes i classificació |
| `activitats.html` | Llista d'activitats |
| `style.css` | Estils comuns de les tres pàgines |
| `script.js` | Dau i marca de la pàgina actual al menú |

És una web **estàtica**: Apache envia els fitxers tal com són, sense executar res al servidor. El JavaScript s'executa al navegador.

---

## 3. Muntatge pas a pas

**Pas 1. Descarregar el repositori**

```bash
cd ~/Documentos/PorjectePuntJoc
git clone -b eric/menu-encargos https://github.com/Eriiicc03/PortalDeJuegos_EBJ.git PortalDeJuegos_EBJ
cd PortalDeJuegos_EBJ/contenedores
```

**Pas 2. Alliberar el port 8081**

El portal del grup en Docker ja fa servir el 8081, així que l'aturo mentre faig la prova:

```bash
docker compose stop web
```

**Pas 3. Engegar Apache amb la carpeta de la web**

```bash
docker run -d --name aea2-apache -p 127.0.0.1:8081:80 \
  -v "$(pwd)/estatica":/usr/local/apache2/htdocs:ro httpd:2.4
```

| Part de la comanda | Per a què |
| --- | --- |
| `-p 127.0.0.1:8081:80` | El port 80 del contenidor surt pel 8081 del meu ordinador, i només en local |
| `-v "$(pwd)/estatica":/usr/local/apache2/htdocs` | La carpeta `estatica/` passa a ser la carpeta que publica Apache |
| `:ro` | Només lectura: Apache no pot modificar els meus fitxers |
| `httpd:2.4` | Imatge oficial d'Apache |

**Pas 4. Tornar al portal del grup quan acabo**

```bash
docker stop aea2-apache && docker rm aea2-apache
docker compose start web
```

---

## 4. Comprovacions

| Comprovació | Què s'espera | Què obtinc | Estat |
| --- | --- | --- | --- |
| **Les tres pàgines** | 200, text/html | 200, text/html | Correcte |
| **CSS i JavaScript** | 200 amb el seu tipus | text/css i text/javascript | Correcte |
| **Pàgina que no existeix** | 404 | 404 | Correcte |
| **Qui respon** | Apache | Apache/2.4.71 (Unix) | Correcte |
| **Registre d'accessos** | Una línia per petició | Sí | Correcte |

**Objectiu:** que Apache serveixi totes les pàgines i els seus recursos, i que una ruta inexistent doni error.

```bash
for p in index.html torneig.html activitats.html style.css script.js noexiste.html; do
  curl -s -o /dev/null -w "$p %{http_code} %{content_type}\n" http://127.0.0.1:8081/$p
done
curl -sI http://127.0.0.1:8081/ | grep -i "^server"
docker logs aea2-apache | tail -3
```

```
index.html 200 text/html
torneig.html 200 text/html
activitats.html 200 text/html
style.css 200 text/css
script.js 200 text/javascript
noexiste.html 404 text/html; charset=iso-8859-1
Server: Apache/2.4.71 (Unix)
"GET /script.js HTTP/1.1" 200 2612
"GET /noexiste.html HTTP/1.1" 404 236
"HEAD / HTTP/1.1" 200 -
```

**Conclusió:** les tres pàgines, el CSS i el JavaScript arriben amb codi **200** i el tipus correcte. Una pàgina que no existeix dona **404**. El registre d'Apache apunta cada petició.

---

## 5. Incidències

En aquest encàrrec no n'he tingut. L'únic punt delicat és el port:

| | |
| --- | --- |
| **Risc** | Si el portal del grup està engegat, `docker run` falla amb `port is already allocated` |
| **Comprovació** | `docker compose ps`: el contenidor `web` fa servir `127.0.0.1:8081` |
| **Com ho evito** | `docker compose stop web` abans de la prova i `docker compose start web` en acabar |
| **Resultat** | La web estàtica respon al 8081 i, en acabar, el portal torna a respondre 200 |

---

## 6. Recorregut d'una petició

| Ordre | Qui | Què fa |
| --- | --- | --- |
| 1 | **Navegador** | Demana http://127.0.0.1:8081/torneig.html |
| 2 | **Docker** | Passa la petició del port 8081 al port 80 del contenidor |
| 3 | **Apache** | Busca `torneig.html` a `/usr/local/apache2/htdocs` (la meva carpeta `estatica/`) |
| 4 | **Apache** | Envia el fitxer tal com és |
| 5 | **Navegador** | Demana `style.css` i `script.js` i executa el JavaScript |

---

## 7. Ús d'IA

He fet servir Claude (Claude Code) per preparar l'entorn i redactar aquest document. Prompt: *«solo quiero que funcione en este ordenador y que la documentación de evidencias explique paso a paso al usuario en cada encargo el proceso que he hecho para instalar cada encargo»*. He revisat les comandes i els resultats són els del meu ordinador.

---

## 8. Documentació consultada

| Tema | Enllaç |
| --- | --- |
| Imatge oficial d'Apache | https://hub.docker.com/_/httpd |
| Bind mounts a Docker | https://docs.docker.com/engine/storage/bind-mounts/ |
| Guia del grup | [INSTALACION.md](../../INSTALACION.md) |
