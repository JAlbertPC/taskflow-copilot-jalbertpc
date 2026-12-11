package com.taskflow.unit;

import com.taskflow.exception.TaskValidationException;
import com.taskflow.model.Priority;
import com.taskflow.model.Task;
import com.taskflow.model.TaskStatus;
import com.taskflow.repository.TaskRepository;
import com.taskflow.service.TaskService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.mockito.ArgumentMatchers.anyString;

@ExtendWith(MockitoExtension.class)
class BusquedaTareasServiceTest {

    @Mock
    private TaskRepository repository;

    @InjectMocks
    private TaskService service;

    private Task tarea(Long id, String titulo) throws TaskValidationException {
        return new Task(id, titulo, null, TaskStatus.TODO, Priority.MED, 1L, null, null);
    }

    @Test
    void buscarPorTitulo_ordenaAlfabeticamentePorTitulo() throws Exception {
        Task optimizar = tarea(5L, "Optimizar consultas de la API");
        Task documentar = tarea(9L, "Documentar la API con Swagger");
        when(repository.findByTitleContainingIgnoreCase("api")).thenReturn(List.of(optimizar, documentar));

        List<Task> resultado = service.buscarPorTitulo("api");

        assertEquals(List.of(documentar, optimizar), resultado);
    }

    @Test
    void buscarPorTitulo_recortaLaConsultaAntesDeBuscar() throws Exception {
        when(repository.findByTitleContainingIgnoreCase("api")).thenReturn(List.of());

        service.buscarPorTitulo("  api ");

        verify(repository).findByTitleContainingIgnoreCase("api");
    }

    @Test
    void buscarPorTitulo_nulo_lanzaValidacionYNoConsultaElRepositorio() {
        assertThrows(TaskValidationException.class, () -> service.buscarPorTitulo(null));

        verify(repository, never()).findByTitleContainingIgnoreCase(anyString());
        verifyNoInteractions(repository);
    }

    @Test
    void buscarPorTitulo_soloEspacios_lanzaValidacionYNoConsultaElRepositorio() {
        assertThrows(TaskValidationException.class, () -> service.buscarPorTitulo("   "));

        verifyNoInteractions(repository);
    }
}
