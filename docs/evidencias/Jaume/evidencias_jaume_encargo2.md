# Jaume · Encàrrec 2 · Portal Punt de Joc en PHP

Document d'evidències de la meva part de l'encàrrec 2: muntar el portal en PHP al meu ordinador amb Apache i PHP-FPM, comprovar que funciona i explicar com ho he fet.

---

## 1. El meu equip

| | |
| --- | --- |
| **Sistema operatiu** | Ubuntu 26.04.1 LTS |
| **Servidor web** | Apache 2.4.66 |
| **Intèrpret PHP** | PHP 8.5.4 (php8.5-fpm) |
| **Unió Apache - PHP** | proxy_fcgi --> PHP-FPM |
| **Carpeta que publica Apache** | /var/www/html |
| **Adreça per provar** | http://localhost/ |

Dades obtingudes amb:

| Comanda | Per a què |
| --- | --- |
| `lsb_release -ds` | Veure la versió d'Ubuntu |
| `apache2 -v` | Veure la versió d'Apache |
| `php-fpm8.5 -v` | Veure la versió del PHP que fa servir la web |

```
Ubuntu 26.04.1 LTS
Server version: Apache/2.4.66 (Ubuntu)
PHP 8.5.4 (fpm-fcgi) (built: Nov 19 2026 00:22:49) (NTS)
```

---

## 2. Què necessita el portal per funcionar

| Peça | Funció |
| --- | --- |
| **apache2** | Atén les peticions del navegador al port 80 |
| **php8.5-fpm** | Servei a part que executa els fitxers .php |
| **Mòduls proxy i proxy_fcgi** | Fan de pont: Apache passa els .php a PHP-FPM |
| **git** | Per descarregar i actualitzar el repositori del grup |

---

## 3. Muntatge pas a pas

**Pas 1. Instal·lar els paquets**

```bash
sudo apt install apache2 php8.5-fpm
```

**Pas 2. Connectar Apache amb PHP-FPM**

| Comanda | Per a què |
| --- | --- |
| `sudo a2enmod proxy proxy_fcgi setenvif` | Activa els mòduls que fan de pont amb FPM |
| `sudo a2enconf php8.5-fpm` | Indica a Apache que enviï els .php a FPM |
| `sudo apache2ctl configtest` | Revisa que la configuració no tingui errors |
| `sudo systemctl restart php8.5-fpm apache2` | Reinicia els dos serveis per aplicar els canvis |

**Pas 3. Comprovar que queden ben enllaçats**

```bash
apache2ctl -M | grep -E "php|proxy"
systemctl is-active apache2 php8.5-fpm
```

```
 proxy_module (shared)
 proxy_fcgi_module (shared)
active
active
```

- Els dos serveis estan **actius**.
- A la llista de mòduls **no hi ha cap php_module**: Apache no interpreta PHP, només el passa a PHP-FPM.

**Pas 4. Publicar el portal**

```bash
sudo cp public/index.php /var/www/html/
ls -la /var/www/html
```

Només copio el contingut de `public/`. El repositori complet és en una altra carpeta, perquè si el posés dins de /var/www/html qualsevol podria descarregar el `.git` o els Markdown des del navegador.

---

## 4. Comprovacions

### Resum

| Comprovació | Què s'espera | Què obtinc | Estat |
| --- | --- | --- | --- |
| **Accés HTTP** | Codi 200 i HTML | 200, text/html, CSS inclòs | Correcte |
| **Contingut generat** | Un bloc per activitat | 3 activitats, 3 blocs | Correcte |
| **Respostes diferents** | L'hora canvia | 21:21:47 i 21:21:52 | Correcte |
| **Codi que arriba al navegador** | Res de PHP | 0 i 0 | Correcte |
| **Qui executa PHP** | PHP-FPM a la web | fpm-fcgi | Correcte |
| **Pàgina d'inici** | / obre el portal PHP | Títol "Punt de Joc" | Correcte |
| **Incidència** | Símptoma, comprovació, solució i nova prova | Memòria cau del navegador | Correcte |
| **Caiguda de PHP-FPM** | 503 sense FPM, 200 en tornar-lo a engegar | 503 i després 200 | Correcte |

### 4.1 Accés HTTP

**Objectiu:** que Apache serveixi el portal i que arribi amb el seu CSS.

```bash
curl -sI http://localhost/index.php
```

```
HTTP/1.1 200 OK
Server: Apache/2.4.66 (Ubuntu)
Content-Type: text/html; charset=UTF-8
```

**Conclusió:** la resposta és **200** amb tipus **text/html**. El CSS és en un bloc `<style>` dins del mateix index.php, així que arriba a la mateixa resposta.

### 4.2 Contingut generat

**Objectiu:** veure que cada element de la llista es converteix en un bloc sense repetir HTML a la plantilla.

```bash
curl -s http://localhost/index.php | grep -c "<article"
```

```
3
```

**Conclusió:** surten **3** blocs, un per activitat. Al codi el `<article>` està escrit una sola vegada i el repeteix el `foreach`.

En afegir una activitat més a la llista:

| Situació | Blocs a la pàgina |
| --- | --- |
| Llista original | 3 |
| Amb una activitat més | 4 |

### 4.3 Respostes diferents

**Objectiu:** demostrar que la pàgina es genera a cada visita.

```bash
curl -s -H "Cache-Control: no-cache" http://localhost/ | grep -o "Respuesta generada en el servidor: [0-9:]*"
sleep 5
curl -s -H "Cache-Control: no-cache" http://localhost/ | grep -o "Respuesta generada en el servidor: [0-9:]*"
```

```
Respuesta generada en el servidor: 21:21:47
Respuesta generada en el servidor: 21:21:52
```

**Conclusió:** l'hora del peu de pàgina canvia entre les dues peticions. La capçalera `no-cache` evita que em tornin una còpia desada.

### 4.4 Codi que arriba al navegador

**Objectiu:** comprovar que el codi PHP no surt del servidor.

```bash
curl -s http://localhost/ | grep -c "<?php"
curl -s http://localhost/ | grep -c "foreach"
```

```
0
0
```

**Conclusió:** al que rep el navegador no hi ha ni etiquetes PHP ni el bucle. Només arriba l'**HTML** que genera PHP.

### 4.5 Qui executa PHP

**Objectiu:** saber amb què s'executa PHP a la web, no només quina versió hi ha instal·lada.

| Comanda | Per a què |
| --- | --- |
| `echo '<?php echo php_sapi_name();' > /var/www/html/sapi.php` | Crear una pàgina de prova que digui qui l'executa |
| `curl -s http://localhost/sapi.php` | Demanar-la a través d'Apache |
| `php -r 'echo php_sapi_name();'` | El mateix però des del terminal |
| `rm /var/www/html/sapi.php` | Esborrar la pàgina de prova |

```
fpm-fcgi
cli
```

**Conclusió:**

| Des d'on | Qui executa PHP |
| --- | --- |
| **Navegador (Apache)** | fpm-fcgi, és a dir, PHP-FPM |
| **Terminal** | cli |

Són dues maneres diferents d'executar PHP, per això `php -v` al terminal no serveix per saber com funciona la web.

### 4.6 Pàgina d'inici

**Objectiu:** que en escriure només l'adreça, sense `index.php`, surti el portal en PHP.

```bash
curl -s http://localhost/ | grep -o "<title>[^<]*"
```

```
<title>Punt de Joc
```

**Conclusió:** a /var/www/html no hi ha cap `index.html`, així que en demanar `/` Apache serveix `index.php`.

---

## 5. Incidències

### 5.1 El navegador mostrava una versió antiga

| | |
| --- | --- |
| **Símptoma** | Després d'actualitzar el portal, al navegador continuava sortint la versió anterior |
| **Comprovació** | Vaig demanar la pàgina amb `curl` i el servidor sí que tornava la versió nova |
| **Causa** | El navegador tenia la pàgina desada a la memòria cau |
| **Solució** | Recarregar forçant amb **Ctrl + F5** |
| **Nova prova** | En recarregar surt la versió nova, igual que amb `curl` |

### 5.2 Portal caigut en aturar PHP-FPM

Prova provocada per veure què passa si falla el servei de PHP.

| Comanda | Per a què |
| --- | --- |
| `sudo systemctl stop php8.5-fpm` | Aturar PHP-FPM a propòsit |
| `curl -sI http://localhost/index.php \| head -n 1` | Veure què respon Apache |
| `tail -n 2 /var/log/apache2/error.log` | Buscar la causa al registre d'errors |
| `sudo systemctl start php8.5-fpm` | Tornar a engegar el servei |
| `curl -sI http://localhost/index.php \| head -n 1` | Comprovar que torna a funcionar |

```
HTTP/1.1 503 Service Unavailable
[proxy:error] (2)No such file or directory: AH02454: FCGI: attempt to connect to Unix domain socket /run/php/php8.5-fpm.sock (localhost:8000) failed
[proxy_fcgi:error] [client ::1:35154] AH01079: failed to make connection to backend: localhost
HTTP/1.1 200 OK
```

| | |
| --- | --- |
| **Símptoma** | El portal respon **503 Service Unavailable** |
| **Comprovació** | Al registre d'Apache surt que no pot connectar amb el socket `/run/php/php8.5-fpm.sock` |
| **Causa** | Amb PHP-FPM aturat el socket no existeix i Apache no té a qui passar el `.php` |
| **Solució** | Tornar a engegar PHP-FPM amb `systemctl start` |
| **Nova prova** | El portal torna a respondre **200 OK** |

---

## 6. Recorregut d'una petició

| Ordre | Qui | Què fa |
| --- | --- | --- |
| 1 | **Navegador** | Demana http://localhost/ |
| 2 | **Apache** | Rep la petició al port 80 i veu que la pàgina és index.php |
| 3 | **proxy_fcgi** | Passa la petició a PHP-FPM |
| 4 | **PHP-FPM** | Executa index.php i genera l'HTML |
| 5 | **Apache** | Torna aquest HTML al navegador |

### Codi font, resposta i dades

| | Al meu portal |
| --- | --- |
| **Codi font** | index.php. És al servidor i mai no s'envia |
| **Resposta HTML** | El que produeix PHP en executar index.php. És l'únic que veu el navegador |
| **Dades persistents** | En aquest encàrrec no n'hi ha. La llista d'activitats és al codi i es crea de nou a cada petició |

---

## 7. Per què ho he fet així

| Elecció | Motiu |
| --- | --- |
| **PHP-FPM i no mod_php** | És el que demana l'encàrrec i deixa PHP com un servei a part d'Apache |
| **Només public/ a /var/www/html** | La resta del repositori, amb el .git i la documentació, no es pot descarregar |
| **Pàgina de prova temporal en lloc de phpinfo()** | Demostra el mateix sense mostrar tota la configuració del servidor |

---

## 8. Documentació consultada

| Tema | Enllaç |
| --- | --- |
| Apache amb PHP-FPM (mod_proxy_fcgi) | https://httpd.apache.org/docs/2.4/mod/mod_proxy_fcgi.html |
| Instal·lació de PHP-FPM | https://www.php.net/manual/es/install.fpm.php |
| Apache a Ubuntu Server | https://documentation.ubuntu.com/server/ |
