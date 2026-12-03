# Contenedores · chuleta rápida

Despliegue de Punto de Juego con Docker (encargo 5). La guía completa está en [docs/INSTALACION.md](../docs/INSTALACION.md) y la explicación de cómo funciona, en [docs/DOCKER.md](../docs/DOCKER.md).

```bash
bash scripts/preparar-docker.sh      # desde la raíz del repo: crea .env y valida
cd contenedores
docker compose up --build -d         # primera vez (o después de cambiar código)
docker compose start                 # encender
docker compose stop                  # apagar (no borra nada)
docker compose ps                    # estado
docker compose logs web php db java  # registros
```

| Abrir | URL |
|---|---|
| Web con el menú de todos los encargos | http://127.0.0.1:8081/ |
| Gestión de torneos (Java) | http://127.0.0.1:8082/tornejos/ |
| Portainer | https://localhost:9443 |

⚠️ No uses `docker compose down -v` ni `docker system prune`: borran la base de datos.
