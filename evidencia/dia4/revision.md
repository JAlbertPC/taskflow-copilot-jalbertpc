# Copilot CLI Session

> [!NOTE]
> - **Session ID:** `cbf41bff-aa1d-4560-8f67-d751992b1287`  
> - **Started:** 12/10/2026, 2:26:49 PM  
> - **Duration:** 14s  
> - **Exported:** 12/10/2026, 2:27:04 PM  

---

<sub>2s</sub>

### User

Revisa evidencia/dia4/summary.diff contra la especificación specs/summary.md.

---

<sub>3s</sub>

### `view`

**view the file at /Users/gant/development/shits/academy/taskflow-api/evidencia/dia4/summary.diff.**

`/Users/gant/development/shits/academy/taskflow-api/evidencia/dia4/summary.diff`

<details>
<summary>281 lines</summary>

```diff
diff --git a/src/main/java/com/taskflow/controller/ProjectController.java b/src/main/java/com/taskflow/controller/ProjectController.java
index bef609e..82905c5 100644
--- a/src/main/java/com/taskflow/controller/ProjectController.java
+++ b/src/main/java/com/taskflow/controller/ProjectController.java
@@ -2,6 +2,7 @@ package com.taskflow.controller;
 
 import com.taskflow.dto.ProjectRequest;
 import com.taskflow.dto.ProjectResponse;
+import com.taskflow.dto.ProjectSummaryResponse;
 import com.taskflow.dto.TaskResponse;
 import com.taskflow.exception.ProjectNotFoundException;
 import com.taskflow.mapper.ProjectMapper;
@@ -86,6 +87,16 @@ public class ProjectController {
         return tareas.stream().map(TaskMapper::aResponse).toList();
     }
 
+    /** GET /projects/{id}/summary — 200 con los conteos; 404 uniforme si el proyecto no existe. */
+    @Operation(summary = "Resumen de un proyecto",
+            description = "Tareas del proyecto por estado (siempre los tres) y cuántas están vencidas. 404 si el proyecto no existe.")
+    @GetMapping("/projects/{id}/summary")
+    public ProjectSummaryResponse getResumen(@PathVariable("id") Long id) {
+        Project proyecto = projectService.buscarPorId(id)
+                .orElseThrow(() -> new ProjectNotFoundException(id));
+        return projectService.resumen(proyecto);
+    }
+
     /**
      * POST /projects — 201 + Location a /projects/{id}. @Valid dispara Bean Validation (400 si falla).
      * El owner sale del JWT — el Authentication (inyectado por Spring Security) trae el username
diff --git a/src/main/java/com/taskflow/dto/ProjectSummaryResponse.java b/src/main/java/com/taskflow/dto/ProjectSummaryResponse.java
new file mode 100644
index 0000000..b6190cd
--- /dev/null
+++ b/src/main/java/com/taskflow/dto/ProjectSummaryResponse.java
@@ -0,0 +1,18 @@
+package com.taskflow.dto;
+
+import com.taskflow.model.TaskStatus;
+
+import java.util.Map;
+
+/**
+ * ProjectSummaryResponse — contrato de salida de GET /projects/{id}/summary:
+ * tareas por estado (siempre los tres estados) y cuántas están vencidas.
+ */
+public record ProjectSummaryResponse(
+        Long projectId,
+        String projectName,
+        long totalTasks,
+        Map<TaskStatus, Long> byStatus,
+        long overdue
+) {
+}
diff --git a/src/main/java/com/taskflow/mapper/ProjectMapper.java b/src/main/java/com/taskflow/mapper/ProjectMapper.java
index 38f44a0..d26b722 100644
--- a/src/main/java/com/taskflow/mapper/ProjectMapper.java
+++ b/src/main/java/com/taskflow/mapper/ProjectMapper.java
@@ -1,7 +1,11 @@
 package com.taskflow.mapper;
 
 import com.taskflow.dto.ProjectResponse;
+import com.taskflow.dto.ProjectSummaryResponse;
 import com.taskflow.model.Project;
+import com.taskflow.model.TaskStatus;
+
+import java.util.Map;
 
 /**
  * ProjectMapper — puente DTO &lt;-&gt; dominio del lado Project. Estático, a mano, sin MapStruct.
@@ -16,6 +20,12 @@ public final class ProjectMapper {
         // no instanciable
     }
 
+    /** Conteos ya calculados por el service -> DTO de salida de GET /projects/{id}/summary. */
+    public static ProjectSummaryResponse aSummary(Project p, long total,
+                                                  Map<TaskStatus, Long> porEstado, long vencidas) {
+        return new ProjectSummaryResponse(p.getId(), p.getName(), total, porEstado, vencidas);
+    }
+
     /** Entidad -> DTO de salida. ownerId sale directo del campo (sin puente por objeto). */
     public static ProjectResponse aResponse(Project p) {
         return new ProjectResponse(p.getId(), p.getName(), p.getDescription(),
diff --git a/src/main/java/com/taskflow/service/ProjectService.java b/src/main/java/com/taskflow/service/ProjectService.java
index b3e9d0f..1a9f75c 100644
--- a/src/main/java/com/taskflow/service/ProjectService.java
+++ b/src/main/java/com/taskflow/service/ProjectService.java
@@ -1,9 +1,12 @@
 package com.taskflow.service;
 
 import com.taskflow.dto.ProjectRequest;
+import com.taskflow.dto.ProjectSummaryResponse;
 import com.taskflow.exception.ProjectNotFoundException;
+import com.taskflow.mapper.ProjectMapper;
 import com.taskflow.model.Project;
 import com.taskflow.model.Task;
+import com.taskflow.model.TaskStatus;
 import com.taskflow.model.User;
 import com.taskflow.repository.ProjectRepository;
 import com.taskflow.repository.TaskRepository;
@@ -12,7 +15,9 @@ import org.springframework.security.core.userdetails.UsernameNotFoundException;
 import org.springframework.stereotype.Service;
 
 import java.time.LocalDate;
+import java.util.EnumMap;
 import java.util.List;
+import java.util.Map;
 import java.util.Optional;
 
 /**
@@ -60,6 +65,21 @@ public class ProjectService {
         return taskRepository.findByProjectId(projectId);
     }
 
+    /**
+     * Resumen de un proyecto: tareas por estado (los tres, aunque valgan 0) y cuántas están vencidas
+     * según Task.estaVencida(). Recibe el proyecto ya encontrado (el 404 lo resuelve el controller).
+     */
+    public ProjectSummaryResponse resumen(Project proyecto) {
+        List<Task> tareas = taskRepository.findByProjectId(proyecto.getId());
+        Map<TaskStatus, Long> porEstado = new EnumMap<>(TaskStatus.class);
+        for (TaskStatus estado : TaskStatus.values()) {
+            porEstado.put(estado, 0L);
+        }
+        tareas.forEach(t -> porEstado.merge(t.getStatus(), 1L, Long::sum));
+        long vencidas = tareas.stream().filter(Task::estaVencida).count();
+        return ProjectMapper.aSummary(proyecto, tareas.size(), porEstado, vencidas);
+    }
+
     /**
      * Crea un proyecto (POST): el request trae name y description; el ownerId NO es una constante
      * — se resuelve del USERNAME AUTENTICADO (el que puso el JWT en el
diff --git a/src/test/java/com/taskflow/slice/ProjectSummaryControllerTest.java b/src/test/java/com/taskflow/slice/ProjectSummaryControllerTest.java
new file mode 100644
index 0000000..3765266
--- /dev/null
+++ b/src/test/java/com/taskflow/slice/ProjectSummaryControllerTest.java
@@ -0,0 +1,69 @@
+package com.taskflow.slice;
+
+import com.taskflow.controller.ProjectController;
+import com.taskflow.dto.ProjectSummaryResponse;
+import com.taskflow.model.Project;
+import com.taskflow.model.TaskStatus;
+import com.taskflow.security.JwtAuthenticationFilter;
+import com.taskflow.service.ProjectService;
+import org.junit.jupiter.api.Test;
+import org.springframework.beans.factory.annotation.Autowired;
+import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
+import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
+import org.springframework.test.context.bean.override.mockito.MockitoBean;
+import org.springframework.test.web.servlet.MockMvc;
+
+import java.util.EnumMap;
+import java.util.Map;
+import java.util.Optional;
+
+import static org.mockito.ArgumentMatchers.any;
+import static org.mockito.Mockito.when;
+import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
+import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
+import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
+
+/** Slice web de GET /projects/{id}/summary: solo la capa HTTP; la lógica se prueba en el unit. */
+@WebMvcTest(ProjectController.class)
+@AutoConfigureMockMvc(addFilters = false)
+class ProjectSummaryControllerTest {
+
+    @Autowired
+    private MockMvc mockMvc;
+
+    @MockitoBean
+    private ProjectService projectService;
+
+    @MockitoBean
+    private JwtAuthenticationFilter jwtAuthenticationFilter;
+
+    @Test
+    void getResumen_existente_devuelve200ConCadaCampo() throws Exception {
+        Map<TaskStatus, Long> porEstado = new EnumMap<>(TaskStatus.class);
+        porEstado.put(TaskStatus.TODO, 1L);
+        porEstado.put(TaskStatus.IN_PROGRESS, 2L);
+        porEstado.put(TaskStatus.DONE, 1L);
+        when(projectService.buscarPorId(2L)).thenReturn(Optional.of(new Project(2L, "App Móvil", "d", 1L, null)));
+        when(projectService.resumen(any(Project.class)))
+                .thenReturn(new ProjectSummaryResponse(2L, "App Móvil", 4, porEstado, 1));
+
+        mockMvc.perform(get("/projects/2/summary"))
+                .andExpect(status().isOk())
+                .andExpect(jsonPath("$.projectId").value(2))
+                .andExpect(jsonPath("$.projectName").value("App Móvil"))
+                .andExpect(jsonPath("$.totalTasks").value(4))
+                .andExpect(jsonPath("$.byStatus.TODO").value(1))
+                .andExpect(jsonPath("$.byStatus.IN_PROGRESS").value(2))
+                .andExpect(jsonPath("$.byStatus.DONE").value(1))
+                .andExpect(jsonPath("$.overdue").value(1));
+    }
+
+    @Test
+    void getResumen_proyectoInexistente_devuelve404() throws Exception {
+        when(projectService.buscarPorId(99L)).thenReturn(Optional.empty());
+
+        mockMvc.perform(get("/projects/99/summary"))
+                .andExpect(status().isNotFound())
+                .andExpect(jsonPath("$.status").value(404));
+    }
+}
diff --git a/src/test/java/com/taskflow/unit/ProjectSummaryServiceTest.java b/src/test/java/com/taskflow/unit/ProjectSummaryServiceTest.java
new file mode 100644
index 0000000..77926d0
--- /dev/null
+++ b/src/test/java/com/taskflow/unit/ProjectSummaryServiceTest.java
@@ -0,0 +1,77 @@
+package com.taskflow.unit;
+
+import com.taskflow.dto.ProjectSummaryResponse;
+import com.taskflow.exception.TaskValidationException;
+import com.taskflow.model.Priority;
+import com.taskflow.model.Project;
+import com.taskflow.model.Task;
+import com.taskflow.model.TaskStatus;
+import com.taskflow.repository.ProjectRepository;
+import com.taskflow.repository.TaskRepository;
+import com.taskflow.repository.UserRepository;
+import com.taskflow.service.ProjectService;
+import org.junit.jupiter.api.Test;
+import org.junit.jupiter.api.extension.ExtendWith;
+import org.mockito.InjectMocks;
+import org.mockito.Mock;
+import org.mockito.junit.jupiter.MockitoExtension;
+
+import java.time.LocalDate;
+import java.util.List;
+import java.util.Map;
+
+import static org.junit.jupiter.api.Assertions.assertEquals;
+import static org.mockito.Mockito.when;
+
+/** Unit de ProjectService.resumen: sin Spring, repositorios mockeados, tareas reales. */
+@ExtendWith(MockitoExtension.class)
+class ProjectSummaryServiceTest {
+
+    @Mock
+    private ProjectRepository projectRepository;
+
+    @Mock
+    private TaskRepository taskRepository;
+
+    @Mock
+    private UserRepository userRepository;
+
+    @InjectMocks
+    private ProjectService service;
+
+    private final Project proyecto = new Project(2L, "App Móvil", "d", 1L, null);
+
+    @Test
+    void resumen_tareasEnLosTresEstados_cuentaPorEstadoYVencidas() throws TaskValidationException {
+        LocalDate pasada = LocalDate.now().minusDays(3);
+        LocalDate futura = LocalDate.now().plusDays(3);
+        when(taskRepository.findByProjectId(2L)).thenReturn(List.of(
+                tarea(1L, TaskStatus.TODO, futura),
+                tarea(2L, TaskStatus.IN_PROGRESS, pasada),   // vencida
+                tarea(3L, TaskStatus.IN_PROGRESS, null),
+                tarea(4L, TaskStatus.DONE, pasada)));        // fecha pasada pero DONE: no vence
+
+        ProjectSummaryResponse r = service.resumen(proyecto);
+
+        assertEquals(2L, r.projectId());
+        assertEquals("App Móvil", r.projectName());
+        assertEquals(4, r.totalTasks());
+        assertEquals(Map.of(TaskStatus.TODO, 1L, TaskStatus.IN_PROGRESS, 2L, TaskStatus.DONE, 1L), r.byStatus());
+        assertEquals(1, r.overdue());
+    }
+
+    @Test
+    void resumen_proyectoSinTareas_todoEnCeroConLosTresEstados() {
+        when(taskRepository.findByProjectId(2L)).thenReturn(List.of());
+
+        ProjectSummaryResponse r = service.resumen(proyecto);
+
+        assertEquals(0, r.totalTasks());
+        assertEquals(Map.of(TaskStatus.TODO, 0L, TaskStatus.IN_PROGRESS, 0L, TaskStatus.DONE, 0L), r.byStatus());
+        assertEquals(0, r.overdue());
+    }
+
+    private Task tarea(Long id, TaskStatus status, LocalDate dueDate) throws TaskValidationException {
+        return new Task(id, "Tarea " + id, "d", status, Priority.MED, 2L, 1L, dueDate);
+    }
+}


[cost: 10% used · $0.27 left]
```

</details>


---

<sub>3s</sub>

### `view`

**view the file at /Users/gant/development/shits/academy/taskflow-api/specs/summary.md.**

`/Users/gant/development/shits/academy/taskflow-api/specs/summary.md`

<details>
<summary>53 lines</summary>

````
## Qué se pide

Un endpoint nuevo, `GET /projects/{id}/summary`, que resume un proyecto: **cuántas tareas tiene en
cada estado y cuántas están vencidas**. Sirve para pintar un tablero sin descargar todas las tareas del
proyecto. Pide el token de `POST /auth/login`, como todo lo que no es público.

## Respuesta 200

```json
{
  "projectId": 2,
  "projectName": "App Móvil",
  "totalTasks": 4,
  "byStatus": { "TODO": 1, "IN_PROGRESS": 2, "DONE": 1 },
  "overdue": 1
}
```

| Campo | Tipo | Qué es |
|---|---|---|
| `projectId` | número | el `id` del proyecto pedido |
| `projectName` | texto | el `name` del proyecto |
| `totalTasks` | número | cuántas tareas tiene el proyecto |
| `byStatus` | objeto | una clave por cada valor de `TaskStatus` (`TODO`, `IN_PROGRESS`, `DONE`), **siempre las tres**, aunque valgan 0 |
| `overdue` | número | cuántas tareas del proyecto cumplen `Task.estaVencida()` |

## Reglas

1. **Vencida** es exactamente lo que ya dice `Task.estaVencida()`: tiene fecha límite, la fecha ya pasó y
   el estado no es `DONE`. Se reutiliza ese método; no se reescribe la regla en el servicio.
2. Un proyecto **sin tareas** responde 200 con `totalTasks` 0, las tres claves de `byStatus` en 0 y `overdue` 0.
3. Un proyecto **que no existe** responde **404** con el `ErrorResponse` uniforme de siempre
   (`ProjectNotFoundException`, igual que `GET /projects/{id}`).
4. **Sin token** responde **401**, como todo lo que no es público.
5. Cualquier usuario autenticado puede pedir el resumen de cualquier proyecto (igual que `GET /projects/{id}/tasks`).

## Resultado esperado con la semilla del perfil `h2`

| Petición | `totalTasks` | `byStatus` | `overdue` |
|---|---|---|---|
| `GET /projects/1/summary` | 5 | `TODO` 3 · `IN_PROGRESS` 1 · `DONE` 1 | 0 (la tarea 2 tiene fecha pasada, pero está `DONE`) |
| `GET /projects/2/summary` | 4 | `TODO` 1 · `IN_PROGRESS` 2 · `DONE` 1 | 1 (la tarea 7) |
| `GET /projects/3/summary` | 0 | `TODO` 0 · `IN_PROGRESS` 0 · `DONE` 0 | 0 |
| `GET /projects/99/summary` | — | — | 404 |

Si antes de probar creaste tareas en un proyecto (por la UI o con el servidor MCP), `totalTasks` y
`TODO` de ese proyecto suben en la misma cantidad. Al reiniciar la app con el perfil `h2` vuelven a
ser los de la tabla.

## Cómo se construye (convenciones de TaskFlow)

- DTO de salida: un `record` en `com.taskflow.dto`, `ProjectSummaryResponse`.
- La lógica de conteo va en el servicio (`ProjectService`), no en el controller.
- El controller solo traduce HTTP: busca el proyecto (404 si no existe) y delega.
- Tests:
  - **unit** del servicio con Mockito: un proyecto con tareas en los tres estados y una vencida; un proyecto sin tareas.
  - **slice** `@WebMvcTest` del controller: 200 con el JSON de arriba y 404 con un proyecto inexistente.
- `mvn -q test` en verde al terminar, sin modificar tests existentes.

## Criterios de aceptación

- [ ] `GET /projects/2/summary` con el token de `ana` devuelve el JSON del ejemplo.
- [ ] `GET /projects/3/summary` devuelve ceros en los cinco números.
- [ ] `GET /projects/99/summary` devuelve 404.
- [ ] `mvn -q test` en verde: los tests de antes más los nuevos.


[cost: 10% used · $0.27 left]
````

</details>


---

<sub>6s</sub>

### `grep`

**Mapping\\(|buscarPorId|estaVencida**

`"Mapping\(|buscarPorId|estaVencida" (src/main/java/com/taskflow/controller/ProjectController.java, src/main/java/com/taskflow/service/ProjectService.java, src/main/java/com/taskflow/model/Task.java)`

<details>
<summary>17 matches</summary>

```
src/main/java/com/taskflow/service/ProjectService.java:53:    public Optional<Project> buscarPorId(Long id) {
src/main/java/com/taskflow/service/ProjectService.java:61:     * controller con buscarPorId; ESTE método, si el proyecto existe pero no tiene tareas, devuelve
src/main/java/com/taskflow/service/ProjectService.java:70:     * según Task.estaVencida(). Recibe el proyecto ya encontrado (el 404 lo resuelve el controller).
src/main/java/com/taskflow/service/ProjectService.java:79:        long vencidas = tareas.stream().filter(Task::estaVencida).count();
src/main/java/com/taskflow/controller/ProjectController.java:53:    @GetMapping("/projects")
src/main/java/com/taskflow/controller/ProjectController.java:63:    @GetMapping("/projects/{id}")
src/main/java/com/taskflow/controller/ProjectController.java:65:        Project proyecto = projectService.buscarPorId(id)
src/main/java/com/taskflow/controller/ProjectController.java:77:    @GetMapping("/projects/{id}/tasks")
src/main/java/com/taskflow/controller/ProjectController.java:81:        projectService.buscarPorId(id)
src/main/java/com/taskflow/controller/ProjectController.java:93:    @GetMapping("/projects/{id}/summary")
src/main/java/com/taskflow/controller/ProjectController.java:95:        Project proyecto = projectService.buscarPorId(id)
src/main/java/com/taskflow/controller/ProjectController.java:107:    @PostMapping("/projects")
src/main/java/com/taskflow/controller/ProjectController.java:121:    @PutMapping("/projects/{id}")
src/main/java/com/taskflow/controller/ProjectController.java:140:    @DeleteMapping("/projects/{id}")
src/main/java/com/taskflow/model/Task.java:152:    public boolean estaVencida() {
src/main/java/com/taskflow/model/Task.java:261:                + (estaVencida() ? " *VENCIDA*" : "")

[cost: 17% used · $0.25 left]
```

</details>


---

<sub>14s</sub>

### Copilot

## Revisión de `evidencia/dia4/summary.diff` contra `specs/summary.md`

Solo leí el diff, la especificación y las líneas de `ProjectController`, `ProjectService` y `Task` que cito. No ejecuté tests ni la app.

| # | Gravedad | Archivo:línea | Punto | Qué pasa | Qué harías |
|---|---|---|---|---|---|
| 1 | Corregir | `ProjectSummaryServiceTest.java` (test 1, aserción de `byStatus`) | 7 | El test compara con `Map.of(...)`. Funciona, pero no comprueba que el `EnumMap` traiga las tres claves cuando faltan estados. Ese caso lo cubre solo el test de proyecto sin tareas. | Añade un caso con tareas en un solo estado (p. ej. solo `TODO`) y verifica que `IN_PROGRESS` y `DONE` valen 0. |
| 2 | Corregir | `ProjectSummaryControllerTest.java` | 7 | Los tests de slice usan `addFilters = false`. Ninguno prueba el 401 sin token (regla 4). | Añade un test de seguridad o integración con filtros activos, o verifica el 401 en `verificar-taskflow`. |
| 3 | Sugerencia | `ProjectSummaryControllerTest.java` (test 200) | 7 | El `ProjectService` está mockeado y devuelve el DTO ya armado. Solo prueba el JSON, que es lo que pide la spec para el slice. Aun así, `any(Project.class)` no comprueba que se pase el proyecto encontrado. | Usa `eq(proyecto)` o un `ArgumentCaptor`. |
| 4 | Sugerencia | `ProjectService.resumen` | 5 | Cuenta en memoria con `findByProjectId`. Es coherente con `getTareas`, pero carga todas las tareas. Una consulta agregada sería más eficiente. | Solo si el volumen lo justifica. |

Lo que sí cumple:
- **Alcance:** solo se tocan controller, DTO, mapper, service y dos tests nuevos. No hay cambios en `SecurityConfig`, `pom.xml`, `application*.yml` ni `DataSeeder`.
- **Tests existentes:** no hay líneas `-` en `src/test/`. Los dos archivos de test son nuevos.
- **Reglas del dominio:** `resumen` usa `Task::estaVencida` y no reescribe la regla.
- **Contrato:** los campos y tipos coinciden con la spec. `byStatus` se inicializa con los tres estados. La ruta no lleva `/api`. El 404 usa `ProjectNotFoundException`.
- **Convenciones:** DTO como `record`, mapper manual, conteo en el service, 404 resuelto en el controller. No hay Lombok ni manejador genérico.
- **Comentarios:** los que leí son verdaderos.

Casos sin test:
- Proyecto con tareas en un solo estado (ver #1).
- 401 sin token (ver #2).
- Los valores de la semilla (proyectos 1, 2 y 3) solo se podrían comprobar contra la app arrancada.

Veredicto: CAMBIOS PEDIDOS

---

<sub>Generated by [GitHub Copilot CLI](https://github.com/features/copilot/cli)</sub>
