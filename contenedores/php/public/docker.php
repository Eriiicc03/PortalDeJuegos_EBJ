<?php
// Encargo 5: despliegue en contenedores. Muestra en vivo qué contenedores atienden la petición.
require __DIR__ . '/../src/funciones.php';

$bd = null;
try {
  $bd = db()->query('SELECT VERSION() AS version, @@hostname AS contenedor')->fetch();
} catch (PDOException $e) {
  http_response_code(503);
  error_log($e->getMessage());
}

$servicios = [
  ['web', 'httpd:2.4', '127.0.0.1:8081 → 80', 'Apache: sirve la web y envía los .php a php:9000'],
  ['php', 'php:8.3-fpm', '— (9000 interno)', 'PHP-FPM: ejecuta el portal y lee la base con portal_lectura'],
  ['db', 'mariadb:10.11', '— (3306 interno)', 'MariaDB: base puntdejoc en el volumen dades'],
  ['java', 'tomcat:10.1-jdk17-temurin', '127.0.0.1:8082 → 8080', 'Tomcat: gestión de torneos con portal_java'],
];

$encargos = [
  ['Encargo 1', 'Web estática', 'HTML, CSS y JavaScript servidos por Apache.', '/estatica/index.html'],
  ['Encargo 2', 'Web dinámica', 'PHP genera la página con datos en arrays.', '/dinamica/'],
  ['Encargo 3', 'Base de datos', 'El portal lee actividades y partidas de MariaDB.', '/'],
  ['Encargo 4', 'Gestión de torneos', 'Aplicación Java en Tomcat que registra resultados.', 'http://127.0.0.1:8082/tornejos/'],
  ['Encargo 5', 'Contenedores', 'Los cuatro servicios en Docker con Compose.', '/docker.php'],
];
?>
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Punt de Joc · Docker</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Lilita+One&family=Nunito:wght@400;700;800&display=swap" rel="stylesheet">
<link rel="stylesheet" href="/estatica/style.css">
<script src="/estatica/script.js" defer></script>
</head>
<body>
<header>
<div class="barra">
<a class="logo" href="/"><span class="logo-dado" data-valor="5" aria-hidden="true"></span>Punt de Joc</a>
<?php $actual = 'docker'; include __DIR__ . '/menu.php'; ?>
</div>
</header>
<main>
<div class="titulo-pagina">
<h1>Despliegue con contenedores</h1>
<p>Encargo 5: el mismo portal, ahora con Apache, PHP-FPM, MariaDB y Tomcat en contenedores Docker.</p>
</div>

<section class="panel">
<h2>Esta página la sirve Docker</h2>
<div class="tabla">
<table>
<caption>Datos obtenidos al generar esta respuesta</caption>
<tbody>
<tr><th>Servidor web</th><td><?= h($_SERVER['SERVER_SOFTWARE'] ?? 'desconocido') ?></td></tr>
<tr><th>Contenedor PHP</th><td><?= h(gethostname() ?: 'desconocido') ?> · PHP <?= h(PHP_VERSION) ?></td></tr>
<?php if ($bd): ?>
<tr><th>Contenedor MariaDB</th><td><?= h($bd['contenedor']) ?> · MariaDB <?= h($bd['version']) ?></td></tr>
<?php else: ?>
<tr><th>Contenedor MariaDB</th><td>No se puede consultar la base de datos: comprueba el servicio db.</td></tr>
<?php endif; ?>
</tbody>
</table>
</div>
</section>

<section class="panel">
<h2>Servicios</h2>
<div class="tabla">
<table>
<thead>
<tr><th>Servicio</th><th>Imagen</th><th>Puerto</th><th>Función</th></tr>
</thead>
<tbody>
<?php foreach ($servicios as [$nombre, $imagen, $puerto, $funcion]): ?>
<tr><td><?= h($nombre) ?></td><td><?= h($imagen) ?></td><td><?= h($puerto) ?></td><td><?= h($funcion) ?></td></tr>
<?php endforeach; ?>
</tbody>
</table>
</div>
<ul class="reglas">
<li>🔗 Red interna: aplicacion</li>
<li>💾 Volumen: dades</li>
<li>🔒 Puertos solo en 127.0.0.1</li>
</ul>
</section>

<section class="panel">
<h2>Recorrido por los encargos</h2>
<div class="tarjetas">
<?php foreach ($encargos as [$encargo, $titulo, $texto, $url]): ?>
<article>
<span class="etiqueta"><?= h($encargo) ?></span>
<h2><?= h($titulo) ?></h2>
<p><?= h($texto) ?></p>
<a class="boton" href="<?= h($url) ?>">Abrir</a>
</article>
<?php endforeach; ?>
</div>
</section>

<section class="panel">
<h2>Administración</h2>
<p>Estado, registros, red y volumen de cada contenedor en Portainer.</p>
<a class="boton azul" href="https://localhost:9443">Abrir Portainer</a>
</section>
</main>
<footer>DAW2 · AEA2 · Encargo 5 · Respuesta generada en el contenedor <?= h(gethostname() ?: '') ?></footer>
</body>
</html>
