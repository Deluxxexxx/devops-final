#!/usr/bin/env bash

ESTUDIANTE="estudiante25"
PREFIJO="est25"
PUERTO="8025"
IMAGEN="${ESTUDIANTE}-api" 
REPORTES="reportes"
LOG="monitoreo.log"
RAIZ="$(pwd)"

mkdir -p "$REPORTES"

ejecutar_gitleaks() {
  echo "[Gitleaks] Buscando secretos en el repositorio..."
  docker run --rm -v "$RAIZ:/repo" \
    -e GIT_CONFIG_COUNT=1 -e GIT_CONFIG_KEY_0=safe.directory -e GIT_CONFIG_VALUE_0=/repo \
    zricethezav/gitleaks:latest detect --source /repo \
    --report-format json --report-path "/repo/$REPORTES/gitleaks.json" --verbose \
    > "$REPORTES/gitleaks.txt" 2>&1
  echo "[Gitleaks] codigo de salida: $? (0 = sin secretos)"
}

ejecutar_semgrep() {
  echo "[Semgrep] Analisis estatico del codigo..."
  docker run --rm -v "$RAIZ:/src" semgrep/semgrep:latest \
    semgrep scan --config auto --json --output "/src/$REPORTES/semgrep.json" /src/app \
    > "$REPORTES/semgrep.txt" 2>&1
  echo "[Semgrep] codigo de salida: $?"
}

ejecutar_syft() {
  echo "[Syft] Generando SBOM de la imagen $IMAGEN..."
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    anchore/syft:latest "$IMAGEN" -o json \
    > "$REPORTES/syft-sbom.json" 2> "$REPORTES/syft.log"
  echo "[Syft] codigo de salida: $?"
}

ejecutar_trivy() {
  echo "[Trivy] Vulnerabilidades de la imagen $IMAGEN..."
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    aquasec/trivy:latest image --quiet --format json "$IMAGEN" \
    > "$REPORTES/trivy.json" 2> "$REPORTES/trivy.log"
  echo "[Trivy] codigo de salida: $?"
}

ejecutar_hadolint() {
  echo "[Hadolint] Buenas practicas del Dockerfile..."
  docker run --rm -i hadolint/hadolint:latest < Dockerfile \
    > "$REPORTES/hadolint.txt" 2>&1
  echo "[Hadolint] codigo de salida: $? (0 = sin avisos)"
}

corregir_permisos() {
  docker run --rm -v "$RAIZ/$REPORTES:/r" alpine:3 \
    chown -R "$(id -u):$(id -g)" /r >/dev/null 2>&1
}

monitorear() {
  local fecha estado
  fecha="$(date '+%Y-%m-%d %H:%M:%S')"
  {
    echo "=============================================="
    echo "[$fecha] Monitoreo de $ESTUDIANTE"
    echo "----------------------------------------------"

    if curl -fsS --max-time 5 "http://localhost:${PUERTO}/health" >/tmp/${PREFIJO}_health.txt 2>/dev/null; then
      estado="OK"
      echo "API: $estado -> $(cat /tmp/${PREFIJO}_health.txt)"
    else
      estado="CAIDA"
      echo "API: $estado (no responde en http://localhost:${PUERTO}/health)"
    fi

    echo "--- Contenedores ---"
    docker ps -a --filter "name=${PREFIJO}_" \
      --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'

    echo "--- Ultimos logs de ${PREFIJO}_api ---"
    docker logs --tail 10 "${PREFIJO}_api" 2>&1
    echo "--- Ultimos logs de ${PREFIJO}_db ---"
    docker logs --tail 5 "${PREFIJO}_db" 2>&1

    echo "Resultado: $estado"
  } | tee -a "$LOG"
}

todo() {
  ejecutar_gitleaks
  ejecutar_semgrep
  ejecutar_syft
  ejecutar_trivy
  ejecutar_hadolint
  corregir_permisos
  monitorear
}

case "${1:-todo}" in
  gitleaks)   ejecutar_gitleaks; corregir_permisos ;;
  semgrep)    ejecutar_semgrep;  corregir_permisos ;;
  syft)       ejecutar_syft ;;
  trivy)      ejecutar_trivy ;;
  hadolint)   ejecutar_hadolint ;;
  monitorear) monitorear ;;
  todo)       todo ;;
  *) echo "Uso: $0 [gitleaks|semgrep|syft|trivy|hadolint|monitorear]"; exit 1 ;;
esac
