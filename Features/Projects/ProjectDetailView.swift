import SwiftUI
import SwiftData

struct ProjectDetailView: View {

    let project: Project

    @StateObject private var viewModel: TaskViewModel

    @State private var isShowingTaskEditor = false
    @State private var taskToEdit: Task?

    init(project: Project, context: ModelContext) {
        self.project = project

        _viewModel = StateObject(
            wrappedValue: TaskViewModel(context: context)
        )
    }

    // MARK: - Computed Properties

    private var projectTasks: [Task] {
        viewModel.tasks
            .filter { $0.projectId == project.id }
            .sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title)
                    == .orderedAscending
            }
    }

    private var progress: Double? {
        PlanningRules.projectProgress(
            projectId: project.id,
            tasks: viewModel.tasks
        )
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            projectHeader

            if let progress {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Прогресс")
                            .foregroundStyle(.secondary)

                        Spacer()

                        Text("\(Int(progress * 100))%")
                            .fontWeight(.semibold)
                    }

                    ProgressView(value: progress)
                }
            }

            Divider()

            HStack {
                Text("Задачи")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                Text("\(projectTasks.count)")
                    .foregroundStyle(.secondary)

                Button {
                    isShowingTaskEditor = true
                } label: {
                    Label("Новая задача", systemImage: "plus")
                }
            }

            if projectTasks.isEmpty {
                ContentUnavailableView(
                    "Пока нет задач",
                    systemImage: "checklist",
                    description: Text("Задачи этого проекта появятся здесь")
                )
            } else {
                List {
                    ForEach(projectTasks) { task in
                        taskRow(task)
                    }
                }
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle(project.name)
        .onAppear {
            viewModel.loadTasks()
        }
        .sheet(isPresented: $isShowingTaskEditor) {
            TaskEditorView(projectId: project.id) { task in
                viewModel.saveTask(task)
            }
        }
        .sheet(item: $taskToEdit) { task in
            TaskEditorView(
                projectId: project.id,
                existingTask: task
            ) { updatedTask in
                viewModel.saveTask(updatedTask)
            }
        }
    }

    // MARK: - Project Header

    private var projectHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(project.name)
                .font(.largeTitle)
                .fontWeight(.bold)

            if let description = project.description,
               !description.isEmpty {
                Text(description)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Task Row

    private func taskRow(_ task: Task) -> some View {
        Button {
            viewModel.toggleTask(task)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: task.isCompleted
                      ? "checkmark.circle.fill"
                      : "circle")
                    .foregroundStyle(
                        task.isCompleted ? .green : .secondary
                    )

                Text(task.title)
                    .strikethrough(task.isCompleted)
                    .foregroundStyle(
                        task.isCompleted ? .secondary : .primary
                    )

                Spacer()

                if let priority = task.priority {
                    Image(systemName: priority.systemImage)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {

            Button {
                taskToEdit = task
            } label: {
                Label("Редактировать", systemImage: "pencil")
            }

            Divider()

            Button(role: .destructive) {
                viewModel.removeTaskFromProject(task)
            } label: {
                Label(
                    "Убрать из проекта",
                    systemImage: "tray"
                )
            }
        }
    }
}
