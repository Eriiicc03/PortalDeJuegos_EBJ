-- 00-cuentas.sql · Cuentas de MariaDB. Lo ejecuta root (sudo mariadb) desde instalar.sh.
-- La contraseña de la cuenta web la sustituye el script (marcador __WEB_PASSWORD__).

-- Cuenta de prácticas / administración (para VS Code): admin / 1234
-- Se crea para localhost (socket) y 127.0.0.1 (TCP), que es por donde conecta VS Code.
CREATE USER IF NOT EXISTS 'admin'@'localhost' IDENTIFIED BY '1234';
CREATE USER IF NOT EXISTS 'admin'@'127.0.0.1' IDENTIFIED BY '1234';
ALTER USER 'admin'@'localhost' IDENTIFIED BY '1234';
ALTER USER 'admin'@'127.0.0.1' IDENTIFIED BY '1234';
GRANT ALL PRIVILEGES ON puntdejoc.* TO 'admin'@'localhost' WITH GRANT OPTION;
GRANT ALL PRIVILEGES ON puntdejoc.* TO 'admin'@'127.0.0.1' WITH GRANT OPTION;

-- Cuenta de la aplicación: solo SELECT en puntdejoc y solo desde 127.0.0.1,
-- que es el mismo origen que usa PHP-FPM (DB_HOST=127.0.0.1).
CREATE USER IF NOT EXISTS 'puntdejoc_web'@'127.0.0.1' IDENTIFIED BY '__WEB_PASSWORD__';
ALTER USER 'puntdejoc_web'@'127.0.0.1' IDENTIFIED BY '__WEB_PASSWORD__';
GRANT SELECT ON puntdejoc.* TO 'puntdejoc_web'@'127.0.0.1';

SHOW GRANTS FOR 'admin'@'127.0.0.1';
SHOW GRANTS FOR 'puntdejoc_web'@'127.0.0.1';
