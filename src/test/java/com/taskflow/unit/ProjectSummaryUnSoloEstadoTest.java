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

/** Caso de la spec sin cubrir: proyecto con tareas en un solo estado, las otras claves deben valer 0. */
@ExtendWith(MockitoExtension.class)
class ProjectSummaryUnSoloEstadoTest {

    @Mock
    private ProjectRepository projectRepository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private ProjectService service;

    private final Project proyecto = new Project(5L, "Solo TODO", "d", 1L, null);

    @Test
    void resumen_tareasSoloEnTodo_losOtrosDosEstadosValenCero() throws TaskValidationException {
        when(taskRepository.findByProjectId(5L)).thenReturn(List.of(
                new Task(1L, "Tarea A", "d", TaskStatus.TODO, Priority.MED, 5L, 1L, LocalDate.now().plusDays(2)),
                new Task(2L, "Tarea B", "d", TaskStatus.TODO, Priority.MED, 5L, 1L, null),
                new Task(3L, "Tarea C", "d", TaskStatus.TODO, Priority.MED, 5L, 1L, null)));

        ProjectSummaryResponse r = service.resumen(proyecto);

        assertEquals(3, r.totalTasks());
        assertEquals(Map.of(TaskStatus.TODO, 3L, TaskStatus.IN_PROGRESS, 0L, TaskStatus.DONE, 0L), r.byStatus());
        assertEquals(0, r.overdue());
    }
}
