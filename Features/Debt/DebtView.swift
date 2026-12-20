import SwiftUI
import SwiftData

struct DebtView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var tasks: [Task] = []
    @State private var errorMessage: String?

    private var repository: SwiftDataDaylineRepository {
        SwiftDataDaylineRepository(context: modelContext)
    }

    private var overdueTasks: [Task] {
        PlanningRules.overdueTasks(from: tasks)
            .sorted {
                ($0.plannedDate ?? .distantFuture) <
                ($1.plannedDate ?? .distantFuture)
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            if overdueTasks.isEmpty {
                ContentUnavailableView(
                    "Нет просроченных задач",
                    systemImage: "checkmark.circle",
                    description: Text("Все задачи под контролем")
                )
            } else {
                List {
                    ForEach(overdueTasks) { task in
                        taskRow(task)
                    }
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .padding()
        .onAppear {
            loadTasks()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Долг")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("\(overdueTasks.count) незавершённых задач")
                .foregroundStyle(.secondary)
        }
    }

    private func taskRow(_ task: Task) -> some View {
        HStack(spacing: 12) {
            Button {
                completeTask(task)
            } label: {
                Image(systemName: "circle")
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.body)

                if let date = task.plannedDate {
                    Text("Запланировано на \(date.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let priority = task.priority {
                Image(systemName: priority.systemImage)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func loadTasks() {
        do {
            tasks = try repository.fetchTasks()
            errorMessage = nil
        } catch {
            errorMessage = "Не удалось загрузить задачи: \(error.localizedDescription)"
        }
    }

    private func completeTask(_ task: Task) {
        var updatedTask = task
        PlanningRules.complete(&updatedTask)

        do {
            try repository.saveTask(updatedTask)
            loadTasks()
        } catch {
            errorMessage = "Не удалось завершить задачу: \(error.localizedDescription)"
        }
    }
}
