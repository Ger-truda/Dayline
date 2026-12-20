import Foundation
import SwiftData

@MainActor
final class SwiftDataDaylineRepository: DaylineRepository {

    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Tasks

    func fetchTasks() throws -> [Task] {
        let descriptor = FetchDescriptor<TaskRecord>()

        return try context.fetch(descriptor).map {
            $0.toDomain()
        }
    }

    func saveTask(_ task: Task) throws {
        let descriptor = FetchDescriptor<TaskRecord>()

        let records = try context.fetch(descriptor)

        if let record = records.first(where: { $0.id == task.id }) {
            record.title = task.title
            record.taskDescription = task.description
            record.isCompleted = task.isCompleted
            record.projectId = task.projectId
            record.plannedDate = task.plannedDate
            record.plannedSection = task.plannedSection?.rawValue
            record.priority = task.priority?.rawValue
            record.tags = task.tags

            let existingSubtasks = Dictionary(
                uniqueKeysWithValues: record.subtasks.map {
                    ($0.id, $0)
                }
            )

            let updatedSubtasks = task.subtasks.map { subtask in
                if let existing = existingSubtasks[subtask.id] {
                    existing.title = subtask.title
                    existing.isCompleted = subtask.isCompleted
                    return existing
                }

                return SubtaskRecord(subtask: subtask)
            }

            let updatedIDs = Set(task.subtasks.map { $0.id })

            for oldSubtask in record.subtasks
                where !updatedIDs.contains(oldSubtask.id) {
                context.delete(oldSubtask)
            }

            record.subtasks = updatedSubtasks

        } else {
            context.insert(TaskRecord(task: task))
        }

        try context.save()
    }

    func deleteTask(id: UUID) throws {
        let descriptor = FetchDescriptor<TaskRecord>()

        let records = try context.fetch(descriptor)

        guard let record = records.first(where: { $0.id == id }) else {
            return
        }

        context.delete(record)
        try context.save()
    }

    // MARK: - Projects

    func fetchProjects() throws -> [Project] {
        let descriptor = FetchDescriptor<ProjectRecord>()

        return try context.fetch(descriptor).map {
            $0.toDomain()
        }
    }

    func saveProject(_ project: Project) throws {
        let descriptor = FetchDescriptor<ProjectRecord>()

        let records = try context.fetch(descriptor)

        if let record = records.first(where: { $0.id == project.id }) {
            record.name = project.name
            record.projectDescription = project.description
            record.color = project.color
        } else {
            context.insert(ProjectRecord(project: project))
        }

        try context.save()
    }

    func deleteProject(id: UUID) throws {
        let projectDescriptor = FetchDescriptor<ProjectRecord>()
        let taskDescriptor = FetchDescriptor<TaskRecord>()

        let projects = try context.fetch(projectDescriptor)
        let tasks = try context.fetch(taskDescriptor)

        // Возвращаем задачи проекта во Входящие.
        for task in tasks where task.projectId == id {
            task.projectId = nil
        }

        if let project = projects.first(where: { $0.id == id }) {
            context.delete(project)
        }

        try context.save()
    }
}
