package com.taskflow.unit;

import com.taskflow.dto.ProjectSummaryResponse;
import com.taskflow.exception.TaskValidationException;
import com.taskflow.model.Priority;
import com.taskflow.model.Project;
import com.taskflow.model.Task;
import com.taskflow.model.TaskStatus;
import com.taskflow.repository.ProjectRepository;
import com.taskflow.repository.TaskRepository;
import com.taskflow.repository.UserRepository;
import com.taskflow.service.ProjectService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.when;

/** Unit de ProjectService.resumen: sin Spring, repositorios mockeados, tareas reales. */
@ExtendWith(MockitoExtension.class)
class ProjectSummaryServiceTest {

    @Mock
    private ProjectRepository projectRepository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private ProjectService service;

    private final Project proyecto = new Project(2L, "App Móvil", "d", 1L, null);

    @Test
    void resumen_tareasEnLosTresEstados_cuentaPorEstadoYVencidas() throws TaskValidationException {
        LocalDate pasada = LocalDate.now().minusDays(3);
        LocalDate futura = LocalDate.now().plusDays(3);
        when(taskRepository.findByProjectId(2L)).thenReturn(List.of(
                tarea(1L, TaskStatus.TODO, futura),
                tarea(2L, TaskStatus.IN_PROGRESS, pasada),   // vencida
                tarea(3L, TaskStatus.IN_PROGRESS, null),
                tarea(4L, TaskStatus.DONE, pasada)));        // fecha pasada pero DONE: no vence

        ProjectSummaryResponse r = service.resumen(proyecto);

        assertEquals(2L, r.projectId());
        assertEquals("App Móvil", r.projectName());
        assertEquals(4, r.totalTasks());
        assertEquals(Map.of(TaskStatus.TODO, 1L, TaskStatus.IN_PROGRESS, 2L, TaskStatus.DONE, 1L), r.byStatus());
        assertEquals(1, r.overdue());
    }

    @Test
    void resumen_proyectoSinTareas_todoEnCeroConLosTresEstados() {
        when(taskRepository.findByProjectId(2L)).thenReturn(List.of());

        ProjectSummaryResponse r = service.resumen(proyecto);

        assertEquals(0, r.totalTasks());
        assertEquals(Map.of(TaskStatus.TODO, 0L, TaskStatus.IN_PROGRESS, 0L, TaskStatus.DONE, 0L), r.byStatus());
        assertEquals(0, r.overdue());
    }

    private Task tarea(Long id, TaskStatus status, LocalDate dueDate) throws TaskValidationException {
        return new Task(id, "Tarea " + id, "d", status, Priority.MED, 2L, 1L, dueDate);
    }
}
