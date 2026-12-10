package com.taskflow.dto;

import com.taskflow.model.TaskStatus;

import java.util.Map;

/**
 * ProjectSummaryResponse — contrato de salida de GET /projects/{id}/summary:
 * tareas por estado (siempre los tres estados) y cuántas están vencidas.
 */
public record ProjectSummaryResponse(
        Long projectId,
        String projectName,
        long totalTasks,
        Map<TaskStatus, Long> byStatus,
        long overdue
) {
}
