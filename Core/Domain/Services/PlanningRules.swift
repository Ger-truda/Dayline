import Foundation

enum PlanningRules {

    // MARK: - Task Completion

    static func complete(_ task: inout Task) {
        task.isCompleted = true

        for index in task.subtasks.indices {
            task.subtasks[index].isCompleted = true
        }
    }

    static func reopen(_ task: inout Task) {
        task.isCompleted = false
    }

    static func updateSubtasks(_ subtasks: [Subtask], in task: inout Task) {
        task.subtasks = subtasks
        if task.isCompleted && subtasks.contains(where: { !$0.isCompleted }) {
            reopen(&task)
        }
    }

    // MARK: - Project Progress

    static func projectProgress(
        projectId: UUID,
        tasks: [Task]
    ) -> Double? {

        let projectTasks = tasks.filter {
            $0.projectId == projectId
        }

        guard !projectTasks.isEmpty else {
            return nil
        }

        let completedCount = projectTasks.filter {
            $0.isCompleted
        }.count

        return Double(completedCount) / Double(projectTasks.count)
    }

    static func tasks(on day: Date, from tasks: [Task], calendar: Calendar = .current) -> [Task] {
        tasks.filter { task in
            guard let date = task.plannedDate else { return false }
            return calendar.isDate(date, inSameDayAs: day)
        }
    }

    // MARK: - Overdue Tasks

    static func overdueTasks(
        from tasks: [Task],
        today: Date = .now
    ) -> [Task] {

        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: today)

        return tasks.filter { task in
            guard
                !task.isCompleted,
                let plannedDate = task.plannedDate
            else {
                return false
            }

            return calendar.startOfDay(for: plannedDate) < startOfToday
        }.sorted {
            ($0.plannedDate ?? .distantFuture) < ($1.plannedDate ?? .distantFuture)
        }
    }
}
