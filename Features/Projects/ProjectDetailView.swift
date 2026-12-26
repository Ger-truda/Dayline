import SwiftUI

struct ProjectDetailView: View {
    let project: Project
    let onNewTask: () -> Void
    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    @EnvironmentObject private var projects: ProjectsViewModel
    @EnvironmentObject private var viewModel: TaskViewModel

    @State private var taskToDelete: Task?

    // MARK: - Computed Properties

    private var projectTasks: [Task] {
        viewModel.tasks
            .filter { $0.projectId == project.id }
            .sorted {
                if $0.isCompleted != $1.isCompleted { return !$0.isCompleted }
                return $0.title.localizedCaseInsensitiveCompare($1.title)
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
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                taskList
            }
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
            HStack {
                Button {
                    projects.selectedProjectID = nil
                } label: {
                    Label("Все проекты", systemImage: "chevron.left")
                }
                .buttonStyle(PressStyle())
                Spacer()
                Menu {
                    ProjectActions(project: project)
                } label: {
                    Label("Действия с проектом", systemImage: "ellipsis.circle")
                        .labelStyle(.iconOnly)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            HStack(spacing: 12) {
                ProjectBadge(icon: project.icon, color: project.color, progress: progress, size: 38)
                Text(project.name)
                    .lineLimit(2)
                    .help(project.name)
                    .font(.largeTitle.bold())
            }

            if let description = project.description,
               !description.isEmpty {
                Text(description)
                    .lineLimit(3)
                    .help(description)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Progress

    private func progressSection(_ progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if progress == 1 {
                    Label("Завершён", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Text("Выполнено: \(projectTasks.filter(\.isCompleted).count) из \(projectTasks.count)")
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\(Int(progress * 100))%")
                    .fontWeight(.semibold)
            }

            ProgressView(value: progress)
                .animation(.smooth(duration: 0.3), value: progress)
        }
    }

    // MARK: - Task Header

    private var taskHeader: some View {
        HStack {
            Text("Задачи")
                .font(.title2)
                .fontWeight(.semibold)

            Spacer()

            DaylineIcon("Новая задача", "plus", action: onNewTask)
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
