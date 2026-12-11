# Proyecto final · Semana 3 · GitHub Copilot

> Plantilla del documento del proyecto final. Se copia a `semana3/README.md` de tu repo
> `taskflow-copilot-JAlbertPC` y se llena **con datos de tu repo**: cada sección dice de dónde
> sale cada valor. Borra las líneas que empiezan con `>` cuando termines.

**Alumno:** `José Alberto Polanco Cervera` · **Usuario de GitHub:** `JAlbertPC`

## 1. Qué construí

> Marca **una** fila con `x` y borra las otras dos.

|     | Feature                                           | Especificación                          |
| --- | ------------------------------------------------- | --------------------------------------- |
| [x] | `GET /tasks/search?q=` — buscar tareas por título | [`specs/search.md`](../specs/search.md) |

## 2. El pull request

- **URL del PR (mergeado):** `https://github.com/JAlbertPC/taskflow-copilot-jalbertpc/pull/5`
- **Commit del merge en `main`:** `b5864e9 (HEAD -> main, origin/main, origin/HEAD) Merge pull request #5 from JAlbertPC/feature/search`
- **Comentarios de Copilot code review:** `1`

## 3. Cómo lo hice

> Una fila por paso. La columna «Evidencia» apunta a un archivo de esta carpeta o a un comando que
> cualquiera puede repetir.

| Paso              | Qué hice                                                   | Evidencia                                                                                                 |
| ----------------- | ---------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Rama y spec       | `git switch -c feature/search` y copié la spec a `specs/`  | `git log --oneline main..feature/search` (antes del merge)                                                |
| Implementación    | `copilot -p "/crear-endpoint-taskflow …"` con `gpt-6-luna` | `semana3/sesion-implementacion.md` (tiene la línea `Skill "crear-endpoint-taskflow" loaded successfully`) |
| Revisión          | agente `revisor` sobre `semana3/proyecto-final.diff`       | `semana3/revision.md` (termina con `Veredicto:`)                                                          |
| Tests             | `mvn test` en verde                                        | `[INFO] Tests run: 84, Failures: 0, Errors: 0, Skipped: 0`                                                |
| Comprobación REST | `verificar.ps1` con `casos-search.ps1`                     | sección 5 de este documento                                                                               |
| Code review       | Copilot en el PR                                           | la pestaña _Files changed_ del PR                                                                         |

## 4. Qué hizo el agente y qué corregí yo

> Una fila por cada cosa que **no** quedó como la pedía la spec o la checklist: la encontró el
> revisor, Copilot code review, un test, `verificar.ps1` o tú leyendo el diff. Si el agente la
> corrigió con un prompt tuyo, dilo; si la corregiste a mano, también. Los hallazgos **falsos**
> (el revisor o Copilot pidieron algo que no hacía falta) también van: en «Qué hizo mal» escribe lo que
> pidieron y en «Cómo quedó» cómo comprobaste que era falso.

| #   | Qué hizo mal el agente (archivo)                                                                                                                                                           | Quién lo detectó                         | Cómo quedó corregido                                                                                                        |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| 1   | Corrió `mvn -q test 2>&1 \| tail -30; echo done` (ocultando el código de salida de Maven) y el intento posterior fue denegado `semana3/sesion-implementacion.md`                           | Copilot code review (PR #5)              | No se editó el transcript, se verificó manualmente `mvn test` (`84` tests en verde) y `14/14 OK`, y se respondió en el hilo |
| 2   | Faltó caso `200` con `[]` y `?q=%20%20` en slice, y tuvo un `verify` redundante en unit (3 sugerencias, `APROBADO`) `BusquedaTareasControllerTest.java` y `BusquedaTareasServiceTest.java` | Agente `revisor` (`semana3/revision.md`) | No requirió cambios, todos los casos quedaron cubiertos en unit y en las comprobaciones REST (`casos-search`)               |

**Lo que el agente hizo bien a la primera** (una o dos líneas): `TaskService.java`, `TaskController.java` y los tests nuevos de `search` compilaron, no modificaron tests existentes y pasaron `mvn test` (`84` tests) y las comprobaciones REST (`14/14 OK`).

## 5. Comprobaciones REST

> Pega completa la salida de
> `pwsh -NoProfile -File .github/skills/verificar-taskflow/verificar.ps1` en la rama `main` después
> del merge (la última línea es `RESULTADO:`).

```text
➜  taskflow-api git:(main) ✗ bash .github/skills/verificar-taskflow/verificar.sh
Repositorio: /Users/gant/development/shits/academy/taskflow-api
URL de la app: http://127.0.0.1:8080
Empaquetando con Maven (mvn -q package -DskipTests), tarda unos segundos...
App arrancando (PID 96006). Esperando a que /info responda...
App lista en 4 s.
[OK]    GET /tasks/overdue devuelve solo la tarea 7
[OK]    GET /tasks/unassigned devuelve las tareas 4 y 6
[OK]    GET /projects/1/summary
[OK]    GET /projects/2/summary
[OK]    GET /projects/3/summary
[OK]    GET /projects/99/summary responde 404
[OK]    GET /projects/1/summary sin token responde 401
[OK]    GET /tasks/search?q=api devuelve 9 y 5, en ese orden
[OK]    GET /tasks/search?q=API devuelve lo mismo (no distingue mayúsculas)
[OK]    GET /tasks/search?q=zzz devuelve 200 con []
[OK]    GET /tasks/search?q=(espacios) responde 400 con el mensaje de la spec
[OK]    GET /tasks/search sin q responde 400 con el mensaje de la spec
[OK]    GET /tasks/search sin token responde 401
App detenida (PID 96006).
[OK]    App apagada: el puerto 8080 ya no responde
RESULTADO: 14/14 OK
➜  taskflow-api git:(main) ✗
```

## 6. Créditos de la semana

> **De dónde sale cada número.** El total del mes: `https://github.com/settings/billing`, en el
> resumen por producto, el de Copilot (con **View details** ves el detalle). Los del proyecto final:
> la línea `AI Credits` que imprime cada `copilot -p` al terminar.

| Qué                                                                                       | AI credits                                          |
| ----------------------------------------------------------------------------------------- | --------------------------------------------------- |
| Usados en diciembre según github.com (incluye semanas anteriores si usaste Copilot antes) | `1,673 (1,500 incluidos + 173 adicionales ($1.73))` |
| Implementación con la skill (`AI Credits` del PF-2)                                       | `23.22`                                             |
| Revisión del `revisor` (`AI Credits` del PF-3)                                            | `6.95`                                              |
| Correcciones del PF-4 y del PF-6, si hubo (`AI Credits`)                                  | `0`                                                 |

