<?php
// Menú común de las páginas PHP: un acceso por encargo.
// Antes de incluirlo, cada página define $actual con la clave de su enlace.
$enlaces = [
  'inicio'      => ['/estatica/index.html',               'Inicio',             'Encargo 1 · Web estática'],
  'torneo'      => ['/estatica/torneig.html',             'Torneo',             'Encargo 1 · Web estática'],
  'actividades' => ['/estatica/activitats.html',          'Actividades',        'Encargo 1 · Web estática'],
  'dinamica'    => ['/dinamica/',                         'PHP',                'Encargo 2 · Web dinámica con PHP'],
  'bd'          => ['/',                                  'Base de datos',      'Encargo 3 · Portal con MariaDB'],
  'java'        => ['http://127.0.0.1:8082/tornejos/',    'Gestión de torneos', 'Encargo 4 · Java y Tomcat'],
  'docker'      => ['/docker.php',                        'Docker',             'Encargo 5 · Contenedores'],
];
$actual ??= '';
?>
      <nav>
<?php foreach ($enlaces as $clave => [$url, $texto, $encargo]): ?>
        <a href="<?= $url ?>" title="<?= $encargo ?>"<?= $clave === $actual ? ' aria-current="page"' : '' ?>><?= $texto ?></a>
<?php endforeach; ?>
      </nav>
