import Foundation

struct Task: Identifiable {
    let id: UUID
    var title: String
    var description: String?

    var isCompleted: Bool

    var projectId: UUID?

    var plannedDate: Date?
    var plannedSection: PlanningSection?

    var priority: TaskPriority?
    var tags: [String]

    var subtasks: [Subtask]

    var completedSubtaskCount: Int {
        subtasks.filter(\.isCompleted).count
    }

    init(
        id: UUID = UUID(),
        title: String,
        description: String? = nil,
        isCompleted: Bool = false,
        projectId: UUID? = nil,
        plannedDate: Date? = nil,
        plannedSection: PlanningSection? = nil,
        priority: TaskPriority? = nil,
        tags: [String] = [],
        subtasks: [Subtask] = []
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.isCompleted = isCompleted
        self.projectId = projectId
        self.plannedDate = plannedDate
        self.plannedSection = plannedSection
        self.priority = priority
        self.tags = tags
        self.subtasks = subtasks
    }
}
