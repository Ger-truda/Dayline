import SwiftUI

struct ProjectDetailView: View {
    let project: Project
    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    @EnvironmentObject private var viewModel: TaskViewModel

    @State private var taskToDelete: Task?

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
                progressSection(progress)
            }

            Divider()

            taskHeader

            if projectTasks.isEmpty {
                ContentUnavailableView(
                    "Пока нет задач",
                    systemImage: "checklist",
                    description: Text("Задачи этого проекта появятся здесь")
                )
            } else {
                taskList
            }

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle(project.name)
        .confirmationDialog(
            "Убрать задачу из проекта?",
            isPresented: isShowingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Убрать задачу", role: .destructive) {
                if let task = taskToDelete {
                    viewModel.removeTaskFromProject(task)
                }

                taskToDelete = nil
            }
        } message: {
            Text("Задача будет возвращена во Входящие.")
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

    // MARK: - Progress

    private func progressSection(_ progress: Double) -> some View {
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

    // MARK: - Task Header

    private var taskHeader: some View {
        HStack {
            Text("Задачи")
                .font(.title2)
                .fontWeight(.semibold)

            Spacer()

            Text("\(projectTasks.count)")
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Task List

    private var taskList: some View {
        List {
            ForEach(projectTasks) { task in
                TaskRow(
                    task: task,
                    projects: nil,
                    onToggle: {
                        viewModel.toggleTask(task)
                    },
                    onEdit: {
                        onTaskEdit(task)
                    },
                    onDelete: {
                        taskToDelete = task
                    },
                    onSelect: {
                        onTaskSelected(task)
                    },
                    isSelected: selectedTask?.id == task.id,
                    removesFromProject: true
                )
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .background(.clear)
    }

    // MARK: - Confirmation

    private var isShowingDeleteConfirmation: Binding<Bool> {
        Binding(
            get: {
                taskToDelete != nil
            },
            set: { isPresented in
                if !isPresented {
                    taskToDelete = nil
                }
            }
        )
    }
}
