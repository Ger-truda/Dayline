import Foundation
import SwiftData

@MainActor
final class SwiftDataDaylineRepository: DaylineRepository {

    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    private func commit() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func taskRecord(id: UUID) throws -> TaskRecord? {
        var query = FetchDescriptor<TaskRecord>(predicate: #Predicate { $0.id == id })
        query.fetchLimit = 1
        return try context.fetch(query).first
    }

    private func projectRecord(id: UUID) throws -> ProjectRecord? {
        var query = FetchDescriptor<ProjectRecord>(predicate: #Predicate { $0.id == id })
        query.fetchLimit = 1
        return try context.fetch(query).first
    }

    // MARK: - Tasks

    func fetchTasks() throws -> [Task] {
        let descriptor = FetchDescriptor<TaskRecord>()

        return try context.fetch(descriptor).map {
            $0.toDomain()
        }
    }

    func saveTask(_ task: Task) throws {
        if let record = try taskRecord(id: task.id) {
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

            let updatedSubtasks = task.subtasks.enumerated().map { index, subtask in
                if let existing = existingSubtasks[subtask.id] {
                    existing.position = index
                    existing.title = subtask.title
                    existing.isCompleted = subtask.isCompleted
                    return existing
                }

                return SubtaskRecord(subtask: subtask, position: index)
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

        try commit()
    }

    private enum MoveError: LocalizedError {
        case missingProject, missingTask

        var errorDescription: String? {
            switch self {
            case .missingProject: "Проект больше не существует."
            case .missingTask: "Задача больше не существует."
            }
        }
    }

    func moveTask(id: UUID, to projectID: UUID?) throws {
        guard let task = try taskRecord(id: id) else { throw MoveError.missingTask }
        if let projectID, try projectRecord(id: projectID) == nil {
            throw MoveError.missingProject
        }
        task.projectId = projectID
        try commit()
    }

    func deleteTask(id: UUID) throws {
        guard let record = try taskRecord(id: id) else { return }

        context.delete(record)
        try commit()
    }

    // MARK: - Projects

    func fetchProjects() throws -> [Project] {
        let descriptor = FetchDescriptor<ProjectRecord>()

        return try context.fetch(descriptor).map {
            $0.toDomain()
        }
    }

    func saveProject(_ project: Project) throws {
        if let record = try projectRecord(id: project.id) {
            record.name = project.name
            record.projectDescription = project.description
            record.color = project.color
            record.icon = project.icon
        } else {
            context.insert(ProjectRecord(project: project))
        }

        try commit()
    }

    func deleteProject(id: UUID) throws {
        guard let project = try projectRecord(id: id) else { return }
        let query = FetchDescriptor<TaskRecord>(predicate: #Predicate { $0.projectId == id })
        for task in try context.fetch(query) {
            task.projectId = nil
        }
        context.delete(project)
        try commit()
    }
}
