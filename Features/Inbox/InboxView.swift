import SwiftUI

struct InboxView: View {
    @EnvironmentObject private var viewModel: TaskViewModel
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel

    let onTaskSelected: (Task?) -> Void
    let selectedTask: Task?

    // MARK: - Computed Properties

    private var inboxTasks: [Task] {
        viewModel.tasks
            .filter { $0.projectId == nil }
            .sorted { first, second in
                if first.isCompleted != second.isCompleted {
                    return !first.isCompleted
                }

                return first.title.localizedCaseInsensitiveCompare(second.title)
                    == .orderedAscending
            }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            header

            if let errorMessage = viewModel.errorMessage {
                ContentUnavailableView(
                    "Ошибка загрузки",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
            } else if inboxTasks.isEmpty {
                ContentUnavailableView(
                    "Входящие пусты",
                    systemImage: "tray",
                    description: Text("Задачи без проекта будут появляться здесь.")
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
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("Входящие")
                    .font(.system(size: 34, weight: .bold))

                Text("\(inboxTasks.count) задач")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                onTaskSelected(nil)
            } label: {
                Label("Новая задача", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Task List

    private var taskList: some View {
        List {
            ForEach(inboxTasks) { task in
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
            .onDelete(perform: deleteTasks)
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .background(.clear)
    }

    // MARK: - Actions

    private func deleteTasks(at offsets: IndexSet) {
        for index in offsets {
            viewModel.deleteTask(inboxTasks[index])
        }
    }
}
