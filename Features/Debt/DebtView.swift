import SwiftUI

struct DebtView: View {
    @EnvironmentObject private var viewModel: TaskViewModel
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel

    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    @State private var today = Date.now

    // MARK: - Computed Properties

    private var overdueTasks: [Task] {
        PlanningRules.overdueTasks(from: viewModel.tasks, today: today)
            .sorted {
                ($0.plannedDate ?? .distantFuture) <
                ($1.plannedDate ?? .distantFuture)
            }
    }

    // MARK: - Body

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
                taskList
            }
        }
        .padding(24)
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            today = .now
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
                        onTaskEdit(task)
                    },
                    onDelete: {
                        viewModel.pendingDeletion = [task]
                    },
                    onSelect: {
                        onTaskSelected(task)
                    },
                    isSelected: selectedTask?.id == task.id,
                    showsScheduling: true
                )
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .background(.clear)
    }
}
