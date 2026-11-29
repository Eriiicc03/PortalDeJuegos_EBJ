# Jaume · Encàrrec 3 · Portal amb MariaDB al meu ordinador

Aquí explico com he muntat la versió amb base de dades del portal al meu ordinador i les proves que he fet. El model, l'ordre dels scripts i els límits de l'esquema estan explicats al document comú del grup: [BASE-DE-DATOS.md](../../BASE-DE-DATOS.md).

---

## 1. Amb què treballo

| | |
| --- | --- |
| **Sistema** | Ubuntu 26.04.1 LTS |
| **Web** | Apache 2.4.66 + PHP 8.5.4 (php8.5-fpm) |
| **Base de dades** | MariaDB 11.8.6 |
| **Extensió PHP** | pdo_mysql (paquet php8.5-mysql) |
| **XAMPP** | Aturat |
| **URL** | http://localhost/ |

**Per a què serveix cada paquet nou:**

| Paquet | Per a què el necessito |
| --- | --- |
| **mariadb-server** | És el servidor: guarda les taules i respon les consultes |
| **mariadb-client** | És la comanda `mariadb`, amb la qual escric SQL al terminal |
| **php8.5-mysql** | Dona a PHP el connector `pdo_mysql` per poder parlar amb MariaDB |

---

## 2. Com es connecten les peces

```
Navegador ──HTTP:80──> Apache ──socket──> PHP-FPM ──PDO──> MariaDB
                       /var/www/html      index.php        puntdejoc
                                          + /var/www/src   127.0.0.1:3306

Terminal ──client mariadb (sudo)──> MariaDB   (crear, carregar, UPDATE)
```

- El **portal** només llegeix: entra amb el compte `puntdejoc`, que només té `SELECT`.
- Els **canvis** (crear taules, carregar dades, canviar un resultat) els faig jo des del terminal amb `sudo mariadb`.

---

## 3. Què he fet

**1. Instal·lar MariaDB i deixar-lo engegat per sempre**

```bash
sudo apt install mariadb-server mariadb-client php8.5-mysql
sudo systemctl enable --now mariadb
```

**2. Mirar on és cada cosa**

```bash
ss -ltnp | grep 3306
sudo mariadb -N -e "SELECT @@datadir, @@port, @@bind_address"
```

```
LISTEN 0  80  127.0.0.1:3306  0.0.0.0:*  users:(("mariadbd",...))
/var/lib/mariadb/   3306   127.0.0.1
```

| Què | On |
| --- | --- |
| **Configuració** | /etc/mysql/mariadb.conf.d/50-server.cnf |
| **Port** | 3306, només a 127.0.0.1 |
| **Dades** | /var/lib/mariadb |
| **Registres** | journal del sistema (`journalctl -u mariadb`) |

Escoltar només a 127.0.0.1 vol dir que des d'un altre ordinador no s'hi pot connectar.

**3. Comprovar que la web té pdo_mysql**

No n'hi ha prou amb `php -m` al terminal, perquè la web la fa anar PHP-FPM. Ho comprovo amb una pàgina temporal:

```bash
echo '<?php echo extension_loaded("pdo_mysql") ? "pdo_mysql carregat" : "pdo_mysql NO"; echo " · ", php_sapi_name();' | sudo tee /var/www/html/ext.php
curl -s http://localhost/ext.php
sudo rm /var/www/html/ext.php
```

```
pdo_mysql carregat · fpm-fcgi
```

**4. Crear la base, el compte i desplegar**

Des de la carpeta del repositori, amb l'script del grup:

```bash
bash scripts/instalar.sh
```

Aquest script crea la base amb les 5 taules, carrega les dades, crea el compte `puntdejoc`, escriu les variables al pool de PHP-FPM i copia `public/` i `src/` a la seva carpeta. A mi em va demanar la contrasenya de `sudo` i una contrasenya nova per al compte web.

**5. Com ha quedat la connexió**

`/etc/php/8.5/fpm/pool.d/zz-puntdejoc.conf` (només el llegeix root):

```ini
[www]
env[DB_HOST] = localhost
env[DB_PORT] = 3306
env[DB_USER] = puntdejoc
env[DB_PASSWORD] = "<contrasenya_del_compte_web>"
env[ALLOW_LAB_WRITE] = 0
```

Les variables han d'estar al pool perquè PHP-FPM és un servei a part: si fes `export` al terminal, PHP-FPM no les veuria.

| Arxiu | On està | Es pot demanar per URL |
| --- | --- | --- |
| `index.php`, `resultats.php` | /var/www/html | Sí |
| `funciones.php` | /var/www/src | No |
| Contrasenya del compte web | Pool de PHP-FPM | No |

---

## 4. Proves

Les he fet en aquest ordre, començant per la classificació inicial.

| Prova | Esperat | Obtingut | |
| --- | --- | --- | --- |
| **Portal inicial** | Aina 3, Cris 1, Dani 1, Biel 0 | Igual, posicions 1, 2, 2, 4 | OK |
| **Canvi des de SQL** | Cris passa a 4 | Cris 4, Aina 3 | OK |
| **Persistència** | Es manté després de reiniciar | Es manté | OK |
| **Permisos** | El compte web no pot fer UPDATE | ERROR 1142 | OK |
| **Restriccions** | 4 insercions rebutjades | 1452, 4025, 1062, 4025 | OK |
| **Fitxers protegits** | funciones.php no surt; resultats.php 403 | 404 i 403 | OK |
| **Incidència** | 503 sense MariaDB, 200 amb MariaDB | 503 i 200 | OK |

### Portal inicial

```bash
curl -s http://localhost/ | grep -c "<article"
```

```
3
```

A la web surten 3 activitats i el peu de la taula diu "2 de 6 partidas jugadas". Aina té 3 punts, Cris i Dani 1 (empatats a la posició 2) i Biel 0.

### Canvi des de SQL

```bash
sudo mariadb < sql/05-actualizacion.sql
```

```
|  3 |  2 | Aina | Cris | NULL |
filas_modificadas: 1
|  3 |  2 | Aina | Cris | B    |
```

En recarregar la pàgina, **Cris té 4 punts** i és primer. No he tocat cap fitxer PHP: el portal torna a llegir la base a cada visita.

### Persistència

```bash
sudo systemctl restart mariadb php8.5-fpm
```

Després del reinici la classificació continua sent Cris 4, Aina 3, Dani 1, Biel 0. Les dades són al disc (/var/lib/mariadb), no a la memòria.

### Permisos

Amb el compte del portal i des del mateix lloc que PHP (localhost):

```bash
mariadb -u puntdejoc -p puntdejoc -e "UPDATE partides SET resultat='A' WHERE id=4"
```

```
ERROR 1142 (42000): UPDATE command denied to user 'puntdejoc'@'localhost' for table `puntdejoc`.`partides`
```

Pot llegir però no modificar. El canvi de la prova anterior el vaig poder fer perquè vaig fer servir `sudo mariadb`.

### Restriccions

```bash
sudo mariadb --force puntdejoc < sql/06-pruebas-restricciones.sql
```

| Què intento | Error | Per què |
| --- | --- | --- |
| Partida amb la inscripció 99, que no existeix | 1452 | Clau forana |
| Activitat amb 0 places | 4025 | `CHECK (places > 0)` |
| Tornar a apuntar Aina a l'activitat 2 | 1062 | `UNIQUE (activitat_id, alias)` |
| Partida d'un jugador contra ell mateix | 4025 | `CHECK (participant_a <> participant_b)` |

Al final continua havent-hi 4 inscripcions i 6 partides.

### Fitxers protegits

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost/src/funciones.php
curl -s http://localhost/resultats.php
```

```
404
Escritura desactivada. Solo disponible en el laboratorio local.
```

`resultats.php` respon amb codi **403**.

### Incidència: MariaDB aturat

```bash
sudo systemctl stop mariadb
curl -s -o /dev/null -w "%{http_code}\n" http://localhost/
sudo tail -n 1 /var/log/apache2/error.log
sudo systemctl start mariadb
curl -s -o /dev/null -w "%{http_code}\n" http://localhost/
```

```
503
[proxy_fcgi:error] AH01071: Got error 'PHP message: SQLSTATE[HY000] [2002] No such file or directory'
200
```

| | |
| --- | --- |
| **Què veig** | La web dona 503 |
| **Què diu el registre** | PHP no troba el socket de MariaDB (`[2002]`) |
| **Per què** | MariaDB està aturat |
| **Què faig** | `sudo systemctl start mariadb` |
| **Resultat** | Torna el 200 i la classificació és la mateixa |

---

## 5. Altres problemes que he tingut

| Problema | Causa | Solució |
| --- | --- | --- |
| `Access denied` en entrar amb el compte `puntdejoc` | Vaig escriure una contrasenya diferent de la que vaig posar a la instal·lació | Fer servir la contrasenya correcta |
| `No existe el archivo` en executar `sql/04-consultas.sql` | Era en una altra carpeta | Entrar a la carpeta del repositori abans |

---

## 6. Respostes

| Pregunta | La meva resposta |
| --- | --- |
| **Qui envia SQL?** | El portal (PHP) envia `SELECT`. Jo envio la resta des del terminal |
| **Client o servidor?** | `mariadbd` és el servidor, que guarda i processa les dades. `mariadb` és el client, el programa on escric les ordres |
| **Quins permisos té PHP?** | Només `SELECT` a la base `puntdejoc`, i només des de localhost |
| **Per què no es perd el rànquing?** | Les partides estan guardades al disc per MariaDB. El rànquing es torna a calcular a cada visita a partir d'aquestes dades |

---

## 7. Fonts

- MariaDB, instal·lació a Ubuntu: https://documentation.ubuntu.com/server/how-to/databases/install-mysql/
- MariaDB, GRANT: https://mariadb.com/kb/en/grant/
- PHP, PDO MySQL: https://www.php.net/manual/es/ref.pdo-mysql.php
- PHP-FPM, configuració del pool: https://www.php.net/manual/es/install.fpm.configuration.php
