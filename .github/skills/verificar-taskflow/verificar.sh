#!/usr/bin/env bash
set -u

PUERTO="${1:-8080}"
ESPERA_MAX_SEG="${2:-120}"
BASE="http://127.0.0.1:${PUERTO}"
RAIZ="$(cd "$(dirname "$0")/../../.." && pwd)"
LOG_APP="${RAIZ}/target/verificar-${PUERTO}-app.log"
LOG_ERR="${RAIZ}/target/verificar-${PUERTO}-app-err.log"
LOG_BUILD="${RAIZ}/target/verificar-${PUERTO}-build.log"

OKS=0
FALLAS=0
APP_PID=""

stop_app() {
  if [[ -n "${APP_PID}" ]] && kill -0 "${APP_PID}" 2>/dev/null; then
    kill "${APP_PID}" 2>/dev/null || true
    for _ in $(seq 1 40); do
      kill -0 "${APP_PID}" 2>/dev/null || break
      sleep 0.5
    done
    kill -9 "${APP_PID}" 2>/dev/null || true
    echo "App detenida (PID ${APP_PID})."
    APP_PID=""
  fi
}

trap stop_app EXIT INT TERM

informar() {
  local nombre="$1" obtenido="$2" esperado="$3"
  if [[ "$obtenido" == "$esperado" ]]; then
    echo "[OK]    $nombre"
    OKS=$((OKS + 1))
  else
    echo "[FALLA] $nombre"
    echo "        esperaba: $esperado"
    echo "        obtuve:   $obtenido"
    FALLAS=$((FALLAS + 1))
  fi
}

http_code_only() {
  local url="$1" auth="${2:-}" code
  if [[ -n "$auth" ]]; then
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 -H "Authorization: Bearer ${auth}" "$url") || true
  else
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "$url") || true
  fi
  [[ -z "$code" || "$code" == "000" ]] && echo "0" || echo "$code"
}

echo "Repositorio: $RAIZ"
echo "URL de la app: $BASE"

if [[ "$(http_code_only "${BASE}/info")" != "0" ]]; then
  echo "[FALLA] Ya hay una app respondiendo en el puerto ${PUERTO}. Detenla y vuelve a correr el script."
  exit 1
fi

echo "Empaquetando con Maven (mvn -q package -DskipTests), tarda unos segundos..."
mkdir -p "${RAIZ}/target"
(cd "$RAIZ" && mvn -q package -DskipTests > "$LOG_BUILD" 2>&1)
RC_BUILD=$?
if [[ $RC_BUILD -ne 0 ]]; then
  echo "[FALLA] mvn package no compilo (exit ${RC_BUILD}). Final de ${LOG_BUILD}:"
  tail -n 20 "$LOG_BUILD"
  exit 1
fi

JAR=$(ls "${RAIZ}/target"/taskflow-api-*.jar 2>/dev/null | head -n 1 || true)
if [[ -z "$JAR" ]]; then
  echo "[FALLA] No hay target/taskflow-api-*.jar tras empaquetar."
  exit 1
fi

(cd "$RAIZ" && exec java -jar "$JAR" --spring.profiles.active=h2 --server.port="$PUERTO" --server.address=127.0.0.1 > "$LOG_APP" 2> "$LOG_ERR") &
APP_PID=$!
echo "App arrancando (PID ${APP_PID}). Esperando a que /info responda..."

INICIO=$(date +%s)
LISTA=0
while (( $(date +%s) - INICIO < ESPERA_MAX_SEG )); do
  kill -0 "$APP_PID" 2>/dev/null || break
  if [[ "$(http_code_only "${BASE}/info")" == "200" ]]; then
    LISTA=1
    break
  fi
  sleep 2
done

if [[ $LISTA -ne 1 ]]; then
  echo "[FALLA] La app no contesta /info tras ${ESPERA_MAX_SEG} s. Final de ${LOG_APP}:"
  tail -n 20 "$LOG_APP" 2>/dev/null || true
  FALLAS=$((FALLAS + 1))
else
  echo "App lista en $(( $(date +%s) - INICIO )) s."
  TOKEN=""
  while (( $(date +%s) - INICIO < ESPERA_MAX_SEG )); do
    LOGIN_RESP=$(curl -s --max-time 10 -X POST "${BASE}/auth/login" -H "Content-Type: application/json" -d '{"username":"ana","password":"ana123"}' || true)
    CANDIDATO=$(python3 -c 'import json,sys; print(json.loads(sys.stdin.read()).get("token",""))' <<< "$LOGIN_RESP" 2>/dev/null || true)
    if [[ -n "$CANDIDATO" ]] && [[ "$(http_code_only "${BASE}/tasks/9" "$CANDIDATO")" == "200" ]]; then
      TOKEN="$CANDIDATO"
      break
    fi
    sleep 2
  done

  if [[ -z "$TOKEN" ]]; then
    echo "[FALLA] Error inesperado: La semilla no termino tras ${ESPERA_MAX_SEG} s"
    FALLAS=$((FALLAS + 1))
  else
    RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/overdue")
    CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
    IDS=$(python3 -c 'import json,sys; print(",".join(str(x["id"]) for x in json.loads(sys.stdin.read())))' <<< "$BODY" 2>/dev/null || true)
    informar "GET /tasks/overdue devuelve solo la tarea 7" "HTTP ${CODE} ids=${IDS}" "HTTP 200 ids=7"

    RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/unassigned")
    CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
    IDS=$(python3 -c 'import json,sys; print(",".join(str(x) for x in sorted(i["id"] for i in json.loads(sys.stdin.read()))))' <<< "$BODY" 2>/dev/null || true)
    informar "GET /tasks/unassigned devuelve las tareas 4 y 6" "HTTP ${CODE} ids=${IDS}" "HTTP 200 ids=4,6"

    check_summary() {
      local id="$1" esperado_txt="$2" nombre_esperado="$3"
      RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/projects/${id}/summary")
      CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
      local texto=""
      if [[ "$CODE" == "200" ]]; then
        texto=$(python3 -c '
import json, sys
d = json.loads(sys.stdin.read())
bs = d.get("byStatus", {})
print("projectId={} totalTasks={} TODO={} IN_PROGRESS={} DONE={} overdue={} projectNameOk={}".format(
    d.get("projectId"), d.get("totalTasks"), bs.get("TODO"), bs.get("IN_PROGRESS"),
    bs.get("DONE"), d.get("overdue"), d.get("projectName") == sys.argv[1]
))
' "$nombre_esperado" <<< "$BODY" 2>/dev/null || true)
      fi
      informar "GET /projects/${id}/summary" "HTTP ${CODE} ${texto}" "HTTP 200 ${esperado_txt} projectNameOk=True"
    }

    check_summary 1 "projectId=1 totalTasks=5 TODO=3 IN_PROGRESS=1 DONE=1 overdue=0" "Plataforma TaskFlow"
    check_summary 2 "projectId=2 totalTasks=4 TODO=1 IN_PROGRESS=2 DONE=1 overdue=1" "App Móvil"
    check_summary 3 "projectId=3 totalTasks=0 TODO=0 IN_PROGRESS=0 DONE=0 overdue=0" "Migración Legacy"

    informar "GET /projects/99/summary responde 404" "HTTP $(http_code_only "${BASE}/projects/99/summary" "$TOKEN")" "HTTP 404"
    informar "GET /projects/1/summary sin token responde 401" "HTTP $(http_code_only "${BASE}/projects/1/summary")" "HTTP 401"
    [[ -f "${RAIZ}/.github/skills/verificar-taskflow/casos-search.sh" ]] && source "${RAIZ}/.github/skills/verificar-taskflow/casos-search.sh"
  fi
fi

stop_app
informar "App apagada: el puerto ${PUERTO} ya no responde" "HTTP $(http_code_only "${BASE}/info")" "HTTP 0"

TOTAL=$((OKS + FALLAS))
if [[ $FALLAS -eq 0 ]]; then
  echo "RESULTADO: ${OKS}/${TOTAL} OK"
  exit 0
else
  echo "RESULTADO: ${FALLAS} de ${TOTAL} con FALLA. Logs de la app: ${LOG_APP}"
  exit 1
fi
