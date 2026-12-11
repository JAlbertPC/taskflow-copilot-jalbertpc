ids_de_body() {
  python3 -c 'import json,sys; d=json.loads(sys.stdin.read()); print(",".join(str(x["id"]) for x in d))' <<< "$1" 2>/dev/null || true
}

msg_de_body() {
  python3 -c 'import json,sys; print(json.loads(sys.stdin.read()).get("message",""))' <<< "$1" 2>/dev/null || true
}

RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/search?q=api")
CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
informar "GET /tasks/search?q=api devuelve 9 y 5, en ese orden" "HTTP ${CODE} ids=$(ids_de_body "$BODY")" "HTTP 200 ids=9,5"

RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/search?q=API")
CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
informar "GET /tasks/search?q=API devuelve lo mismo (no distingue mayúsculas)" "HTTP ${CODE} ids=$(ids_de_body "$BODY")" "HTTP 200 ids=9,5"

RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/search?q=zzz")
CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
informar "GET /tasks/search?q=zzz devuelve 200 con []" "HTTP ${CODE} ids=$(ids_de_body "$BODY")" "HTTP 200 ids="

MENSAJE_SEARCH="El parámetro 'q' es obligatorio."
RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/search?q=%20%20")
CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
informar "GET /tasks/search?q=(espacios) responde 400 con el mensaje de la spec" "HTTP ${CODE} $(msg_de_body "$BODY")" "HTTP 400 ${MENSAJE_SEARCH}"

RESP=$(curl -s --max-time 10 -w "\n%{http_code}" -H "Authorization: Bearer ${TOKEN}" "${BASE}/tasks/search")
CODE="${RESP##*$'\n'}"; BODY="${RESP%$'\n'*}"
informar "GET /tasks/search sin q responde 400 con el mensaje de la spec" "HTTP ${CODE} $(msg_de_body "$BODY")" "HTTP 400 ${MENSAJE_SEARCH}"

informar "GET /tasks/search sin token responde 401" "HTTP $(http_code_only "${BASE}/tasks/search?q=api")" "HTTP 401"
