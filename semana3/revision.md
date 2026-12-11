# Copilot CLI Session

> [!NOTE]
> - **Session ID:** `00c4906a-9c8c-4ece-9b7c-08760a9a7b5b`  
> - **Started:** 12/11/2026, 2:53:00 PM  
> - **Duration:** 19s  
> - **Exported:** 12/11/2026, 2:53:19 PM  

---

<sub>2s</sub>

### User

Revisa semana3/proyecto-final.diff contra la especificación specs/search.md.

---

<sub>4s</sub>

### `view`

**view the file at /Users/gant/development/shits/academy/taskflow-api/semana3/proyecto-final.diff.**

`/Users/gant/development/shits/academy/taskflow-api/semana3/proyecto-final.diff`

<details>
<summary>194 lines</summary>

```diff
diff --git a/src/main/java/com/taskflow/controller/TaskController.java b/src/main/java/com/taskflow/controller/TaskController.java
index e4d06b9..0128cfe 100644
--- a/src/main/java/com/taskflow/controller/TaskController.java
+++ b/src/main/java/com/taskflow/controller/TaskController.java
@@ -88,6 +88,15 @@ public class TaskController {
         return taskService.sinResponsable().stream().map(TaskMapper::aResponse).toList();
     }
 
+    /** GET /tasks/search?q= — tareas cuyo título contiene q, ordenadas por título. 400 si q falta o está vacío. */
+    @Operation(summary = "Busca tareas por título",
+            description = "Coincidencia parcial sin distinguir mayúsculas, ordenada por título. 400 si q falta o está vacío.")
+    @GetMapping("/tasks/search")
+    public List<TaskResponse> searchTasks(@RequestParam(name = "q", required = false) String q)
+            throws TaskValidationException {
+        return taskService.buscarPorTitulo(q).stream().map(TaskMapper::aResponse).toList();
+    }
+
     /** GET /tasks/{id} — 200 con TaskResponse, o 404 uniforme (orElseThrow -> advice). */
     @Operation(summary = "Obtiene una tarea por id",
             description = "200 con el TaskResponse; 404 uniforme si el id no existe.")
diff --git a/src/main/java/com/taskflow/service/TaskService.java b/src/main/java/com/taskflow/service/TaskService.java
index 771d8ce..14375a9 100644
--- a/src/main/java/com/taskflow/service/TaskService.java
+++ b/src/main/java/com/taskflow/service/TaskService.java
@@ -104,6 +104,19 @@ public class TaskService {
                 .toList();
     }
 
+    /**
+     * Busca tareas cuyo título contiene q (sin distinguir mayúsculas), ordenadas por título.
+     * q se recorta con strip(); si falta o queda vacío lanza TaskValidationException.
+     */
+    public List<Task> buscarPorTitulo(String q) throws TaskValidationException {
+        if (q == null || q.strip().isEmpty()) {
+            throw new TaskValidationException("El parámetro 'q' es obligatorio.");
+        }
+        return repository.findByTitleContainingIgnoreCase(q.strip()).stream()
+                .sorted(TaskOrders.POR_TITULO)
+                .toList();
+    }
+
     /** Lista solo las tareas vencidas, ordenadas por fecha límite ascendente. */
     public List<Task> vencidas() {
         return repository.findAll().stream()
diff --git a/src/test/java/com/taskflow/slice/BusquedaTareasControllerTest.java b/src/test/java/com/taskflow/slice/BusquedaTareasControllerTest.java
new file mode 100644
index 0000000..b46cf9f
--- /dev/null
+++ b/src/test/java/com/taskflow/slice/BusquedaTareasControllerTest.java
@@ -0,0 +1,67 @@
+package com.taskflow.slice;
+
+import com.taskflow.controller.TaskController;
+import com.taskflow.exception.TaskValidationException;
+import com.taskflow.model.Priority;
+import com.taskflow.model.Task;
+import com.taskflow.model.TaskStatus;
+import com.taskflow.security.JwtAuthenticationFilter;
+import com.taskflow.service.ProjectService;
+import com.taskflow.service.TaskService;
+import org.junit.jupiter.api.Test;
+import org.springframework.beans.factory.annotation.Autowired;
+import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
+import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
+import org.springframework.test.context.bean.override.mockito.MockitoBean;
+import org.springframework.test.web.servlet.MockMvc;
+
+import java.util.List;
+
+import static org.mockito.Mockito.when;
+import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
+import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
+import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
+
+@WebMvcTest(TaskController.class)
+@AutoConfigureMockMvc(addFilters = false)
+class BusquedaTareasControllerTest {
+
+    @Autowired
+    private MockMvc mockMvc;
+
+    @MockitoBean
+    private TaskService taskService;
+
+    @MockitoBean
+    private ProjectService projectService;
+
+    @MockitoBean
+    private JwtAuthenticationFilter jwtAuthenticationFilter;
+
+    @Test
+    void search_conQ_devuelve200ConLasTareasEnElOrdenDelServicio() throws Exception {
+        Task documentar = new Task(9L, "Documentar la API con Swagger", null, TaskStatus.TODO,
+                Priority.MED, 1L, null, null);
+        Task optimizar = new Task(5L, "Optimizar consultas de la API", null, TaskStatus.TODO,
+                Priority.HIGH, 1L, null, null);
+        when(taskService.buscarPorTitulo("api")).thenReturn(List.of(documentar, optimizar));
+
+        mockMvc.perform(get("/tasks/search").param("q", "api"))
+                .andExpect(status().isOk())
+                .andExpect(jsonPath("$.length()").value(2))
+                .andExpect(jsonPath("$[0].id").value(9))
+                .andExpect(jsonPath("$[0].title").value("Documentar la API con Swagger"))
+                .andExpect(jsonPath("$[1].id").value(5))
+                .andExpect(jsonPath("$[1].title").value("Optimizar consultas de la API"));
+    }
+
+    @Test
+    void search_sinQ_devuelve400ConMensajeUniforme() throws Exception {
+        when(taskService.buscarPorTitulo(null))
+                .thenThrow(new TaskValidationException("El parámetro 'q' es obligatorio."));
+
+        mockMvc.perform(get("/tasks/search"))
+                .andExpect(status().isBadRequest())
+                .andExpect(jsonPath("$.message").value("El parámetro 'q' es obligatorio."));
+    }
+}
diff --git a/src/test/java/com/taskflow/unit/BusquedaTareasServiceTest.java b/src/test/java/com/taskflow/unit/BusquedaTareasServiceTest.java
new file mode 100644
index 0000000..65df946
--- /dev/null
+++ b/src/test/java/com/taskflow/unit/BusquedaTareasServiceTest.java
@@ -0,0 +1,72 @@
+package com.taskflow.unit;
+
+import com.taskflow.exception.TaskValidationException;
+import com.taskflow.model.Priority;
+import com.taskflow.model.Task;
+import com.taskflow.model.TaskStatus;
+import com.taskflow.repository.TaskRepository;
+import com.taskflow.service.TaskService;
+import org.junit.jupiter.api.Test;
+import org.junit.jupiter.api.extension.ExtendWith;
+import org.mockito.InjectMocks;
+import org.mockito.Mock;
+import org.mockito.junit.jupiter.MockitoExtension;
+
+import java.util.List;
+
+import static org.junit.jupiter.api.Assertions.assertEquals;
+import static org.junit.jupiter.api.Assertions.assertThrows;
+import static org.mockito.Mockito.never;
+import static org.mockito.Mockito.verify;
+import static org.mockito.Mockito.verifyNoInteractions;
+import static org.mockito.Mockito.when;
+import static org.mockito.ArgumentMatchers.anyString;
+
+@ExtendWith(MockitoExtension.class)
+class BusquedaTareasServiceTest {
+
+    @Mock
+    private TaskRepository repository;
+
+    @InjectMocks
+    private TaskService service;
+
+    private Task tarea(Long id, String titulo) throws TaskValidationException {
+        return new Task(id, titulo, null, TaskStatus.TODO, Priority.MED, 1L, null, null);
+    }
+
+    @Test
+    void buscarPorTitulo_ordenaAlfabeticamentePorTitulo() throws Exception {
+        Task optimizar = tarea(5L, "Optimizar consultas de la API");
+        Task documentar = tarea(9L, "Documentar la API con Swagger");
+        when(repository.findByTitleContainingIgnoreCase("api")).thenReturn(List.of(optimizar, documentar));
+
+        List<Task> resultado = service.buscarPorTitulo("api");
+
+        assertEquals(List.of(documentar, optimizar), resultado);
+    }
+
+    @Test
+    void buscarPorTitulo_recortaLaConsultaAntesDeBuscar() throws Exception {
+        when(repository.findByTitleContainingIgnoreCase("api")).thenReturn(List.of());
+
+        service.buscarPorTitulo("  api ");
+
+        verify(repository).findByTitleContainingIgnoreCase("api");
+    }
+
+    @Test
+    void buscarPorTitulo_nulo_lanzaValidacionYNoConsultaElRepositorio() {
+        assertThrows(TaskValidationException.class, () -> service.buscarPorTitulo(null));
+
+        verify(repository, never()).findByTitleContainingIgnoreCase(anyString());
+        verifyNoInteractions(repository);
+    }
+
+    @Test
+    void buscarPorTitulo_soloEspacios_lanzaValidacionYNoConsultaElRepositorio() {
+        assertThrows(TaskValidationException.class, () -> service.buscarPorTitulo("   "));
+
+        verifyNoInteractions(repository);
+    }
+}


[cost: 8% used · $0.27 left]
```

</details>


---

<sub>4s</sub>

### `view`

**view the file at /Users/gant/development/shits/academy/taskflow-api/specs/search.md.**

`/Users/gant/development/shits/academy/taskflow-api/specs/search.md`

<details>
<summary>70 lines</summary>

````
# Especificación — `GET /tasks/search?q=`

## Qué

Un endpoint que busca tareas por su título, en todos los proyectos, para encontrar una tarea sin
recorrer la lista completa. «api» encuentra «Documentar la API con Swagger».

```
GET /tasks/search?q=api
Authorization: Bearer <token>
```

## Reglas

1. Coincide toda tarea cuyo `title` **contiene** `q`, sin distinguir mayúsculas de minúsculas. La
   consulta ya existe en el repositorio: `TaskRepository.findByTitleContainingIgnoreCase(String)`.
   Úsala; no escribas SQL, `@Query` ni un filtro sobre `findAll()`.
2. Antes de buscar, `q` se recorta con `strip()`: `"  api "` busca `"api"`.
3. `q` es obligatorio. Si falta, o si después de recortarlo queda vacío, responde **`400`** con el
   `ErrorResponse` uniforme de siempre y el mensaje `El parámetro 'q' es obligatorio.`. Para eso el
   servicio lanza `TaskValidationException`, que el `GlobalExceptionHandler` ya convierte en 400.
4. Orden: alfabético por título, con el comparador que ya existe, `TaskOrders.POR_TITULO`.
5. Respuesta: `200` con una lista de `TaskResponse` (el mismo DTO que `GET /tasks`, con el mapper que
   ya existe, `TaskMapper.aResponse`). Si nada coincide, `200` con `[]`.
6. Seguridad: igual que el resto de `/tasks` (sin token → `401`). No cambies `SecurityConfig`.

## Dónde

- **Sin DTO ni mapper nuevos**: la respuesta es una lista del `TaskResponse` que ya existe.
- Método nuevo en `TaskService`:
  `public List<Task> buscarPorTitulo(String q) throws TaskValidationException`.
- Endpoint nuevo en `TaskController`: `@GetMapping("/tasks/search")`, con
  `@RequestParam(name = "q", required = false) String q`. El `required = false` es a propósito: así
  el «falta `q`» llega al servicio y sale con el mismo 400 uniforme que el «`q` vacío».
- Hoy `GET /tasks/search` responde `400` con «El parámetro 'id' tiene un valor ilegible»: lo atrapa
  `GET /tasks/{id}`. Con el endpoint nuevo, Spring prefiere la ruta literal `/tasks/search` sin
  importar en qué orden declares los métodos. No escribas un comentario que diga lo contrario.

> **Por qué no se reutiliza `ReportService.buscarPorTitulo`**, que hace casi lo mismo: habría que
> inyectar `ReportService` en `TaskController`, y el slice `TaskControllerTest` (que no puedes tocar)
> dejaría de arrancar. Medido: sus 10 tests fallan con `No qualifying bean of type
> 'com.taskflow.service.ReportService'`. Es la regla «no agregues dependencias nuevas al constructor
> de un controller que ya existe» de la skill `crear-endpoint-taskflow`.

## Tests que deben existir al terminar

Los dos en **clases nuevas** (las que ya existen no se tocan):

- **Unit** `src/test/java/com/taskflow/unit/BusquedaTareasServiceTest.java`, con
  `@Mock TaskRepository` e `@InjectMocks TaskService`:
  - el repositorio devuelve dos tareas en orden **no** alfabético y el servicio las regresa ordenadas
    por título (el test falla si quitas el orden);
  - `"  api "` llama al repositorio con `"api"` (`verify`);
  - `null` y `"   "` lanzan `TaskValidationException` y el repositorio **nunca** se llama.
- **Slice** `src/test/java/com/taskflow/slice/BusquedaTareasControllerTest.java`, con
  `@WebMvcTest(TaskController.class)`, `@AutoConfigureMockMvc(addFilters = false)` y `@MockitoBean`
  de `TaskService`, `ProjectService` (el constructor de `TaskController` recibe los dos) y
  `JwtAuthenticationFilter`:
  - `GET /tasks/search?q=api` → `200` y el JSON trae los ids y títulos que devolvió el servicio, en
    ese orden;
  - `GET /tasks/search` sin `q`, con el servicio lanzando `TaskValidationException` → `400` y
    `$.message` = `El parámetro 'q' es obligatorio.`.

## Resultado esperado con la semilla

Con la app arrancada con el perfil `h2` y el token de `ana`:

| Petición | Resultado |
|---|---|
| `GET /tasks/search?q=api` | `200`, ids `[9, 5]`: «Documentar la API con Swagger» y «Optimizar consultas de la API», en ese orden |
| `GET /tasks/search?q=API` | lo mismo: `[9, 5]` |
| `GET /tasks/search?q=zzz` | `200` con `[]` |
| `GET /tasks/search?q=%20%20` | `400` con `message` = `El parámetro 'q' es obligatorio.` |
| `GET /tasks/search` | `400` con el mismo mensaje |
| `GET /tasks/search?q=api` sin token | `401` |

## Restricciones para el agente

- No modifiques, borres ni desactives ningún test existente.
- No toques archivos fuera de `TaskService.java`, `TaskController.java` y las dos clases de test
  nuevas.
- Al terminar, `mvn -q test` tiene que pasar completo.

El pull request del proyecto final lleva además `semana3/`, `.github/skills/verificar-taskflow/casos-search.ps1`
y una línea nueva en `verificar.ps1`. Esos archivos los agregas tú en el proceso (PF-2 a PF-7 de la guía),
no el agente: no cuentan contra esta restricción.


[cost: 8% used · $0.27 left]
````

</details>


---

<sub>7s</sub>

### `grep`

**findByTitleContainingIgnoreCase|POR\_TITULO|class TaskValidationException|^import .\*(TaskOrders|TaskValidationException|RequestParam)**

`"findByTitleContainingIgnoreCase|POR_TITULO|class TaskValidationException|^import .*(TaskOrders|TaskValidationException|RequestParam)" (src/main)`

<details>
<summary>17 matches</summary>

```
src/main/java/com/taskflow/exception/TaskValidationException.java:12:public class TaskValidationException extends Exception {
src/main/java/com/taskflow/service/TaskOrders.java:33:    /** POR_TITULO — orden alfabético por título, sin distinguir mayúsculas/minúsculas. */
src/main/java/com/taskflow/service/TaskOrders.java:34:    public static final Comparator<Task> POR_TITULO =
src/main/java/com/taskflow/config/DataSeeder.java:3:import com.taskflow.exception.TaskValidationException;
src/main/java/com/taskflow/mapper/TaskMapper.java:5:import com.taskflow.exception.TaskValidationException;
src/main/java/com/taskflow/service/TaskService.java:6:import com.taskflow.exception.TaskValidationException;
src/main/java/com/taskflow/service/TaskService.java:115:        return repository.findByTitleContainingIgnoreCase(q.strip()).stream()
src/main/java/com/taskflow/service/TaskService.java:116:                .sorted(TaskOrders.POR_TITULO)
src/main/java/com/taskflow/controller/TaskController.java:8:import com.taskflow.exception.TaskValidationException;
src/main/java/com/taskflow/controller/TaskController.java:26:import org.springframework.web.bind.annotation.RequestParam;
src/main/java/com/taskflow/controller/ProjectController.java:26:import org.springframework.web.bind.annotation.RequestParam;
src/main/java/com/taskflow/repository/TaskRepository.java:35:    List<Task> findByTitleContainingIgnoreCase(String fragment);
src/main/java/com/taskflow/model/Task.java:3:import com.taskflow.exception.TaskValidationException;
src/main/java/com/taskflow/service/ReportService.java:78:     * derived: el LIKE lo hace la BD (findByTitleContainingIgnoreCase); viajan menos filas que traer todo y filtrar en memoria.
src/main/java/com/taskflow/service/ReportService.java:81:        return repo.findByTitleContainingIgnoreCase(q);
src/main/java/com/taskflow/advice/GlobalExceptionHandler.java:7:import com.taskflow.exception.TaskValidationException;

[cost: 15% used · $0.25 left]
```

</details>


---

<sub>7s</sub>

### `grep`

**public Task\\(|TaskValidationException**

`"public Task\(|TaskValidationException" (src/main/java/com/taskflow/model/Task.java, src/main/java/com/taskflow/exception/GlobalExceptionHandler.java)`

<details>
<summary>36 matches</summary>

```
[grep content: 32 matches across 1 file(s) under src/main/java/com/taskflow/model; delimited groups]

Task.java (32 match(es)):
  3: import com.taskflow.exception.TaskValidationException;
  4- import jakarta.persistence.Column;
  5- import jakarta.persistence.Entity;
  6- import jakarta.persistence.EnumType;
  107:     public Task(Long id, String title, String description, TaskStatus status,
  108-                 Priority priority, Long projectId, Long assigneeId, LocalDate dueDate)
  109:             throws TaskValidationException {
  110-         // Invariante 1: título obligatorio, 3-120 chars.
  111-         if (title == null || title.isBlank()) {
  112:             throw new TaskValidationException("El título es obligatorio (no puede ir vacío).");
  113-         }
  114-         if (title.length() < TITULO_MIN || title.length() > TITULO_MAX) {
  115:             throw new TaskValidationException(
  116-                     "El título debe tener entre " + TITULO_MIN + " y " + TITULO_MAX
  117-                             + " caracteres; recibí " + title.length() + ": \"" + title + "\".");
  118-         }
  121:             throw new TaskValidationException(
  122-                     "Una tarea no puede existir sin proyecto (projectId == null).");
  123-         }
  124-         this.id = id;
  141:             throws TaskValidationException {
  142-         if (dueDate != null && dueDate.isBefore(LocalDate.now())) {
  143:             throw new TaskValidationException(
  144-                     "La fecha límite no puede estar en el pasado: " + dueDate + ".");
  145-         }
  146-         return new Task(null, title, description, TaskStatus.TODO, priority, projectId, assigneeId, dueDate);
  210:     public void setStatus(TaskStatus status) throws TaskValidationException {
  211-         if (status == TaskStatus.DONE && assigneeId == null) {
  212:             throw new TaskValidationException(
  213-                     "No se puede marcar como " + TaskStatus.DONE
  214-                             + " una tarea sin responsable: \"" + title + "\".");
  215-         }

(Warning: Some search paths were skipped because they do not exist: src/main/java/com/taskflow/exception/GlobalExceptionHandler.java)

[cost: 15% used · $0.25 left]
```

</details>


---

<sub>19s</sub>

### Copilot

| # | Gravedad | Archivo:línea | Punto | Qué pasa | Qué harías |
|---|---|---|---|---|---|
| 1 | Sugerencia | `BusquedaTareasControllerTest` (diff, test 1) | 7 | No hay test para "nada coincide → `200` con `[]`" (regla 5). | Agregar un test con `thenReturn(List.of())` y `jsonPath("$.length()").value(0)`. |
| 2 | Sugerencia | `BusquedaTareasControllerTest` (diff, test 2) | 7 | El 400 solo se prueba con `q` ausente. El caso `q` vacío (`?q=%20%20`) solo se prueba en el service. | Opcional: un test más con `?q=%20%20`. |
| 3 | Sugerencia | `BusquedaTareasServiceTest` (diff, test `nulo`) | 7 | `verify(never(), anyString())` y `verifyNoInteractions` dicen lo mismo, así que uno sobra. | Dejar solo `verifyNoInteractions(repository)`. |

**Lo que sí cumple**
- **Alcance:** el diff toca solo `TaskService`, `TaskController` y las dos clases de test nuevas. No toca `SecurityConfig`, `pom.xml` ni la semilla.
- **Tests existentes:** no hay líneas `-` en `src/test/`. Los tests nuevos son archivos nuevos, sin `@Disabled`.
- **Reglas del dominio:** usa `findByTitleContainingIgnoreCase`, `TaskOrders.POR_TITULO` y `TaskMapper::aResponse`. Los tres existen en el repo y no se reescriben a mano. La regla de `strip()` y la validación están en el service, no en el controller.
- **Contrato:** la ruta es `/tasks/search` y `required = false`. El mensaje `El parámetro 'q' es obligatorio.` es idéntico al de la spec. Devuelve `List<TaskResponse>` sin DTO ni mapper nuevos.
- **Convenciones:** no agrega dependencias al constructor del controller, no usa Lombok y no agrega manejador genérico.
- **Comentarios:** son ciertos. Ninguno afirma que el orden de declaración importe frente a `/tasks/{id}`.
- **Tests que prueban algo:** el test de orden falla si se quita el `sorted`, porque la entrada es no alfabética (O antes de D). El test de `strip` usa `verify` con `"api"`. El test del slice también fallaría si `/tasks/{id}` capturara la ruta.

**Casos sin test**
- Sin coincidencias → `200` con `[]` (hallazgo 1).
- `q` solo espacios a nivel HTTP (hallazgo 2).
- `401` sin token. El slice usa `addFilters = false`, así que eso se cubre solo con `casos-search.ps1`, que la spec manda agregar aparte.
- Que la búsqueda ignore mayúsculas depende del repositorio. Ningún test lo cubre y la spec no lo pide.

No ejecuté `mvn -q test`, porque no tengo herramientas para correr comandos. Los tests no los ejecuté, así que no afirmo que pasen.

Veredicto: APROBADO

---

<sub>Generated by [GitHub Copilot CLI](https://github.com/features/copilot/cli)</sub>
