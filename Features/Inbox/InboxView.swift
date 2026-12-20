import SwiftUI
import SwiftData

struct InboxView: View {

    @StateObject private var viewModel: TaskViewModel
    @State private var isShowingTaskEditor = false
    @State private var taskToEdit: Task?
    
    init(context: ModelContext) {
        _viewModel = StateObject(
            wrappedValue: TaskViewModel(context: context)
        )
    }

    private var inboxTasks: [Task] {
        viewModel.tasks
            .filter { $0.projectId == nil }
            .sorted { first, second in
                first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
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
                        taskRow(task)
                    }
                    .onDelete(perform: deleteTasks)
                }
                .listStyle(.inset)
            }
        }
        .padding(32)
        .onAppear {
            viewModel.loadTasks()
        }
        .sheet(isPresented: $isShowingTaskEditor) {
            TaskEditorView(projectId: nil) { task in
                viewModel.saveTask(task)
            }
        }
        .sheet(item: $taskToEdit) { task in
            TaskEditorView(
                projectId: nil,
                existingTask: task
            ) { updatedTask in
                viewModel.saveTask(updatedTask)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {

            VStack(alignment: .leading, spacing: 6) {
                Text("Входящие")
                    .font(.system(size: 32, weight: .bold))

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

    // MARK: - Task Row

    private func taskRow(_ task: Task) -> some View {
        HStack(spacing: 12) {

            Button {
                toggleTask(task)
            } label: {
                Image(
                    systemName: task.isCompleted
                        ? "checkmark.circle.fill"
                        : "circle"
                )
                .foregroundStyle(
                    task.isCompleted ? .green : .secondary
                )
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .strikethrough(task.isCompleted)

                if let description = task.description,
                   !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer()

            if let priority = task.priority {
                Image(systemName: priority.systemImage)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 5)
        .contextMenu {
            Button {
                taskToEdit = task
            } label: {
                Label("Редактировать", systemImage: "pencil")
            };
            Divider()

            Button(role: .destructive) {
                viewModel.deleteTask(task)
            } label: {
                Label("Удалить задачу", systemImage: "trash")
            }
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
