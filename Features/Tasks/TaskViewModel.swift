import SwiftUI
import SwiftData
import Combine

@MainActor
final class TaskViewModel: ObservableObject {

    @Published private(set) var tasks: [Task] = []
    @Published var errorMessage: String?

    private let repository: any DaylineRepository

    init(repository: any DaylineRepository) {
        self.repository = repository
    }

    @Published var selectedTaskID: UUID?

    var selectedTask: Task? {
        tasks.first { $0.id == selectedTaskID }
    }

    // MARK: - Loading

    func loadTasks() {
        do {
            tasks = try repository.fetchTasks()
            if selectedTaskID != nil && selectedTask == nil { selectedTaskID = nil }
            errorMessage = nil
        } catch {
            errorMessage = "Не удалось загрузить задачи: \(error.localizedDescription)"
        }
    }

    // MARK: - Saving

    @discardableResult
    func saveTask(_ task: Task) -> Bool {
        do {
            try repository.saveTask(task)
            loadTasks()
            return true
        } catch {
            errorMessage = "Не удалось сохранить задачу: \(error.localizedDescription)"
            return false
        }
    }

    func addInboxTask(title: String) -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return saveTask(Task(title: trimmed))
    }

    func scheduleTask(id: UUID, for date: Date?) {
        guard var task = tasks.first(where: { $0.id == id }) else { return }
        task.plannedDate = date.map { Calendar.current.startOfDay(for: $0) }
        saveTask(task)
    }

    func moveTask(id: UUID, toSection section: PlanningSection?) {
        guard var task = tasks.first(where: { $0.id == id }),
              task.plannedSection != section else { return }
        task.plannedSection = section
        saveTask(task)
    }

    // A drop from Debt changes both fields in a single save.
    @discardableResult
    func placeTask(id: UUID, on day: Date, in section: PlanningSection?) -> Bool {
        guard var task = tasks.first(where: { $0.id == id }) else { return false }
        let calendar = Calendar.current
        let sameDay = task.plannedDate.map { calendar.isDate($0, inSameDayAs: day) } ?? false
        if sameDay && task.plannedSection == section { return true }
        if !sameDay { task.plannedDate = calendar.startOfDay(for: day) }
        task.plannedSection = section
        return saveTask(task)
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

    func toggleSubtask(id: UUID, in taskID: UUID) {
        guard var task = tasks.first(where: { $0.id == taskID }),
              let index = task.subtasks.firstIndex(where: { $0.id == id }) else { return }
        var subtasks = task.subtasks
        subtasks[index].isCompleted.toggle()
        PlanningRules.updateSubtasks(subtasks, in: &task)
        saveTask(task)
    }

    // MARK: - Deletion

    @Published var pendingDeletion: [Task] = []

    func confirmDeletion(_ pending: [Task]) {
        pendingDeletion = []
        for task in pending {
            deleteTask(task)
            if errorMessage != nil { break }
        }
    }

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
        moveTask(id: task.id, to: nil)
    }

    func moveTask(id: UUID, to projectID: UUID?) {
        do {
            try repository.moveTask(id: id, to: projectID)
            loadTasks()
        } catch {
            errorMessage = "Не удалось перенести задачу: \(error.localizedDescription)"
        }
    }
}
