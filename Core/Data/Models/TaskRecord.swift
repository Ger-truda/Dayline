import Foundation
import SwiftData

@Model
final class TaskRecord {

    @Attribute(.unique)
    var id: UUID

    var title: String
    var taskDescription: String?

    var isCompleted: Bool

    var projectId: UUID?

    var plannedDate: Date?
    var plannedSection: String?

    var priority: String?
    var tags: [String]

    @Relationship(deleteRule: .cascade)
    var subtasks: [SubtaskRecord]

    init(
        id: UUID = UUID(),
        title: String,
        taskDescription: String? = nil,
        isCompleted: Bool = false,
        projectId: UUID? = nil,
        plannedDate: Date? = nil,
        plannedSection: String? = nil,
        priority: String? = nil,
        tags: [String] = [],
        subtasks: [SubtaskRecord] = []
    ) {
        self.id = id
        self.title = title
        self.taskDescription = taskDescription
        self.isCompleted = isCompleted
        self.projectId = projectId
        self.plannedDate = plannedDate
        self.plannedSection = plannedSection
        self.priority = priority
        self.tags = tags
        self.subtasks = subtasks
    }
}

extension TaskRecord {

    convenience init(task: Task) {
        self.init(
            id: task.id,
            title: task.title,
            taskDescription: task.description,
            isCompleted: task.isCompleted,
            projectId: task.projectId,
            plannedDate: task.plannedDate,
            plannedSection: task.plannedSection?.rawValue,
            priority: task.priority?.rawValue,
            tags: task.tags,
            subtasks: task.subtasks.enumerated().map { index, subtask in
                SubtaskRecord(subtask: subtask, position: index)
            }
        )
    }

    func toDomain() -> Task {
        Task(
            id: id,
            title: title,
            description: taskDescription,
            isCompleted: isCompleted,
            projectId: projectId,
            plannedDate: plannedDate,
            plannedSection: plannedSection.flatMap {
                PlanningSection(rawValue: $0)
            },
            priority: priority.flatMap {
                TaskPriority(rawValue: $0)
            },
            tags: tags,
            subtasks: subtasks.sorted {
                ($0.position ?? Int.max) < ($1.position ?? Int.max)
            }.map { $0.toDomain() }
        )
    }
}
