<?php
// Formulario de escritura de resultados. Con ALLOW_LAB_WRITE=0 (lo que pide el encargo)
// responde 403: los resultados se cambian con SQL, no desde la web.
require __DIR__ . '/../src/funciones.php';

if (!escriptura_permesa()) {
  http_response_code(403);
  header('Content-Type: text/plain; charset=utf-8');
  echo "403 · Escritura desactivada (ALLOW_LAB_WRITE=0). Los resultados se actualizan por SQL.\n";
  exit;
}

http_response_code(501);
header('Content-Type: text/plain; charset=utf-8');
echo "Escritura no implementada en esta versión.\n";
