import SwiftUI
import SwiftData

struct InboxView: View {

    @EnvironmentObject private var viewModel: TaskViewModel
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @State private var isShowingTaskEditor = false
    @State private var taskToEdit: Task?
    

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
                List {
                    ForEach(inboxTasks) { task in
                        TaskRow(
                            task: task,
                            projects: projectsViewModel.projects,
                            onToggle: {
                                viewModel.toggleTask(task)
                            },
                            onEdit: {
                                taskToEdit = task
                            },
                            onDelete: {
                                viewModel.deleteTask(task)
                            }
                        )
                        .sheet(item: $taskToEdit) { task in
                            TaskEditorView(
                                projectId: task.projectId,
                                existingTask: task
                            ) { updatedTask in
                                viewModel.saveTask(updatedTask)
                            }
                        }
                    }
                    .onDelete(perform: deleteTasks)
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .background(.clear)            }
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
                isShowingTaskEditor = true
            } label: {
                Label("Новая задача", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Data

    private func toggleTask(_ task: Task) {
        viewModel.toggleTask(task)
    }

    private func deleteTasks(at offsets: IndexSet) {
        for index in offsets {
            let task = inboxTasks[index]
            viewModel.deleteTask(task)
        }
    }
}
