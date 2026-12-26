import SwiftUI

struct DebtView: View {
    @EnvironmentObject private var viewModel: TaskViewModel
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel

    let onTaskSelected: (Task?) -> Void
    let selectedTask: Task?

    // MARK: - Computed Properties

    private var overdueTasks: [Task] {
        PlanningRules.overdueTasks(from: viewModel.tasks)
            .sorted {
                ($0.plannedDate ?? .distantFuture) <
                ($1.plannedDate ?? .distantFuture)
            }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            header

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }

            if overdueTasks.isEmpty {
                ContentUnavailableView(
                    "Нет просроченных задач",
                    systemImage: "checkmark.circle",
                    description: Text("Все задачи под контролем")
                )
            } else {
                taskList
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

    // MARK: - Task List

    private var taskList: some View {
        List {
            ForEach(overdueTasks) { task in
                TaskRow(
                    task: task,
                    projects: projectsViewModel.projects,
                    onToggle: {
                        viewModel.toggleTask(task)
                    },
                    onEdit: {
                        onTaskSelected(task)
                    },
                    onDelete: {
                        viewModel.deleteTask(task)
                    },
                    onSelect: {
                        onTaskSelected(task)
                    },
                    isSelected: selectedTask?.id == task.id
                )
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .background(.clear)
    }
}
