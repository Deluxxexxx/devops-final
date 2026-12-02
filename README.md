# Proyecto final DevOps - estudiante25

API de tareas (Flask) con base de datos PostgreSQL, desplegada con Docker Compose en el servidor de clase, con analisis de seguridad (DevSecOps) y monitoreo.

- **Repositorio:** https://github.com/Deluxxexxx/devops-final
- **Servidor:** 178.128.14.98 (usuario `estudiante25`)
- **API:** http://178.128.14.98:8025/health
- **Contenedores:** `est25_db` (PostgreSQL, sin puerto publicado) y `est25_api` (puerto `8025:5000`)

## Que hace el proyecto

La API permite gestionar tareas. Se conecta a PostgreSQL por la red interna de Docker (puerto 5432); la base de datos no se expone al exterior. Cada peticion genera un log JSON que se consulta con `docker logs`.

| Metodo | Ruta | Uso |
| ------ | ---- | --- |
| GET | `/` | Informacion del servicio |
| GET | `/health` | Estado de la API y la base de datos |
| GET | `/tareas` | Lista las tareas |
| POST | `/tareas` | Crea una tarea `{"titulo": "..."}` |
| PUT | `/tareas/<id>` | Actualiza `{"titulo": "...", "completada": true}` |
| DELETE | `/tareas/<id>` | Elimina una tarea |

## Comandos usados, en orden

### 1. Git y GitHub (en mi PC / navegador)

1. Fork de https://github.com/jsansis-utp/devops-final hacia mi cuenta (boton **Fork**).

### 2. Conexion y preparacion en el servidor

```bash
ssh estudiante25@178.128.14.98        # conexion al servidor
pwd                                    # ver donde estoy
ls                                     # listar contenido
cd ~/estudiante25                      # entrar a mi carpeta
git clone https://github.com/Deluxxexxx/devops-final.git
cd devops-final
ls -la                                 # ver archivos, incluidos los ocultos
git config user.name "Mi Nombre"
git config user.email "mi_correo@ejemplo.com"
```

### 3. Revisar contenedores anteriores

```bash
docker ps -a                           # ver si hay contenedores viejos mios
docker stop est25_db est25_api         # solo si existen
docker rm est25_db est25_api           # solo si existen
```

Solo se tocan contenedores con mi prefijo `est25`.

### 4. Configuracion (.env)

```bash
cp .env.example .env                   # crear .env desde la plantilla
nano .env                              # ajustar valores
chmod 600 .env                         # solo yo puedo leerlo
cat .gitignore                         # comprobar que .env esta ignorado
```

Valores ajustados en `.env`:

```
ESTUDIANTE=estudiante25
API_PORT=8025
POSTGRES_DB=tareas
POSTGRES_USER=estudiante
POSTGRES_PASSWORD=<clave propia, no se publica>
DB_HOST=db
DB_PORT=5432
```

`DB_PORT=5432` es el puerto interno de la red de Docker (no se usa el puerto 54XX) y `DB_HOST=db` es el nombre del servicio en el `docker-compose.yml`. El `.env` **no se sube a GitHub**.

### 5. Docker Compose

```bash
nano docker-compose.yml                # crear el archivo
docker compose config                  # validar la sintaxis
docker compose up -d --build           # construir y levantar
docker compose ls                      # comprobar el proyecto estudiante25
docker ps                              # ver est25_db y est25_api
docker volume ls | grep estudiante25   # ver mi volumen
```

### 6. Verificacion

```bash
curl http://localhost:8025/health
curl -X POST http://localhost:8025/tareas -H "Content-Type: application/json" -d '{"titulo":"Primera tarea"}'
curl http://localhost:8025/tareas
docker logs --tail 10 est25_api
```

Tambien desde fuera del servidor: http://178.128.14.98:8025/health

### 7. DevSecOps

```bash
nano seguridad.sh                      # crear el script
chmod +x seguridad.sh                  # darle permiso de ejecucion
./seguridad.sh                         # Gitleaks, Semgrep, Syft, Trivy, Hadolint + monitoreo
ls -l reportes/                        # ver los reportes generados
```

| Herramienta | Que revisa | Reporte |
| ----------- | ---------- | ------- |
| Gitleaks | Secretos en el repositorio | `reportes/gitleaks.json`, `gitleaks.txt` |
| Semgrep | Analisis estatico del codigo | `reportes/semgrep.json`, `semgrep.txt` |
| Syft | SBOM (inventario de dependencias) de la imagen | `reportes/syft-sbom.json` |
| Trivy | Vulnerabilidades de la imagen | `reportes/trivy.json` |
| Hadolint | Buenas practicas del Dockerfile | `reportes/hadolint.txt` |

### 8. Monitoreo

```bash
./seguridad.sh monitorear              # ejecutar solo el monitoreo
cat monitoreo.log                      # ver el historial con fechas
```

La funcion `monitorear` comprueba `/health`, muestra el estado de los contenedores `est25_*`, imprime los ultimos logs y agrega todo, con fecha, a `monitoreo.log`.

### 9. Subir a GitHub

```bash
git status
git add README.md docker-compose.yml seguridad.sh
git commit -m "Agrega docker-compose, seguridad.sh y README"
git add -f reportes/ monitoreo.log     # -f porque estan en .gitignore; se suben como evidencia
git commit -m "Agrega reportes de seguridad y log de monitoreo"
git push origin main
git log --oneline --graph
```

## Seguridad

- `.env` esta en `.gitignore` y nunca se sube; solo se versiona `.env.example`.
- La base de datos no publica puertos; solo la API puede alcanzarla por la red de Docker.
- Gitleaks verifica que no haya secretos en el historial.
- Solo se administran contenedores con prefijo `est25`.
