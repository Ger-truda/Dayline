import SwiftUI
import SwiftData
import Combine

@MainActor
final class TaskViewModel: ObservableObject {

    @Published private(set) var tasks: [Task] = []
    @Published var errorMessage: String?

    private let repository: SwiftDataDaylineRepository

    init(context: ModelContext) {
        self.repository = SwiftDataDaylineRepository(context: context)
    }

    // MARK: - Loading

    func loadTasks() {
        do {
            tasks = try repository.fetchTasks()
            errorMessage = nil
        } catch {
            errorMessage = "Не удалось загрузить задачи: \(error.localizedDescription)"
        }
    }

    // MARK: - Saving

    func saveTask(_ task: Task) {
        do {
            try repository.saveTask(task)
            loadTasks()
        } catch {
            errorMessage = "Не удалось сохранить задачу: \(error.localizedDescription)"
        }
    }

    // MARK: - Completion

    func toggleTask(_ task: Task) {
        var updatedTask = task

        if updatedTask.isCompleted {
            PlanningRules.reopen(&updatedTask)
        } else {
            PlanningRules.complete(&updatedTask)
        }

        saveTask(updatedTask)
    }

    // MARK: - Deletion

    func deleteTask(_ task: Task) {
        do {
            try repository.deleteTask(id: task.id)
            loadTasks()
        } catch {
            errorMessage = "Не удалось удалить задачу: \(error.localizedDescription)"
        }
    }

    // MARK: - Project

    func removeTaskFromProject(_ task: Task) {
        var updatedTask = task
        updatedTask.projectId = nil

        saveTask(updatedTask)
    }
}
