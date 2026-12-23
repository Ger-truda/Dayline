import SwiftUI
import SwiftData

struct DebtView: View {

    @EnvironmentObject private var viewModel: TaskViewModel

    // MARK: - Overdue Tasks

    private var overdueTasks: [Task] {
        PlanningRules.overdueTasks(from: viewModel.tasks)
            .sorted {
                ($0.plannedDate ?? .distantFuture) <
                ($1.plannedDate ?? .distantFuture)
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {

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
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .background(.clear)  
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .padding(24)
        .onAppear {
            viewModel.loadTasks()
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Долг")
                .font(.system(size: 34, weight: .bold))

            Text("\(overdueTasks.count) незавершённых задач")
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Task Row

    private func taskRow(_ task: Task) -> some View {
        HStack(spacing: 12) {

            Button {
                viewModel.toggleTask(task)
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
}
