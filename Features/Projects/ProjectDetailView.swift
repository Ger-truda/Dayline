import SwiftUI

struct ProjectDetailView: View {
    let project: Project
    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    @EnvironmentObject private var projects: ProjectsViewModel
    @EnvironmentObject private var viewModel: TaskViewModel

    @Environment(\.colorScheme) private var scheme
    @Environment(\.daylineAccent) private var accent
    @State private var compactHeader = false

    private var projectTint: Color {
        ProjectPalette.tint(project.color, scheme: scheme, fallback: accent)
    }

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
        VStack(alignment: .leading, spacing: DaylineSpacing.section) {
            projectHeader

            Text("Задачи").font(.title2.weight(.semibold))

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
                    .tint(projectTint)
            }
        }
        .padding(DaylineSpacing.page)
        .onGeometryChange(for: Bool.self) { $0.size.width < 520 || $0.size.height < 550 } action: {
            compactHeader = $0
        }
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
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: DaylineSpacing.section) {
                HStack(spacing: DaylineSpacing.inline) {
                    Button {
                        projects.selectedProjectID = nil
                    } label: {
                        Label("Все проекты", systemImage: "chevron.left")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, DaylineSpacing.section)
                            .frame(height: 32)
                            .glassEffect(.regular.interactive(), in: Capsule())
                    }
                    .buttonStyle(PressStyle())
                    Spacer(minLength: 0)
                    Menu {
                        ProjectActions(project: project)
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.headline)
                            .frame(width: 32, height: 32)
                            .glassEffect(.regular.interactive(), in: Circle())
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .accessibilityLabel("Действия с проектом")
                }

                Spacer(minLength: compactHeader ? DaylineSpacing.inline : DaylineSpacing.large)

                HStack(spacing: DaylineSpacing.section) {
                    ProjectBadge(icon: project.icon, color: project.color, progress: progress, size: 42)
                        .padding(DaylineSpacing.inline)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))

                    VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
                        Text(project.name)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                            .help(project.name)
                        if let description = project.description, !description.isEmpty {
                            Text(description)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .help(description)
                        }
                    }
                }
            }
            .padding(DaylineSpacing.section)
            .frame(maxWidth: .infinity, minHeight: compactHeader ? 146 : 184, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .background { ProjectCover(tint: projectTint) }

            if let progress {
                progressSection(progress)
                    .padding(DaylineSpacing.section)
            }
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(projectTint.opacity(0.16))
                .allowsHitTesting(false)
        }
    }

    private func progressSection(_ progress: Double) -> some View {
        VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
            HStack(spacing: DaylineSpacing.inline) {
                if progress == 1 {
                    Label("Завершён", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(projectTint)
                } else {
                    Text("Выполнено: \(projectTasks.filter(\.isCompleted).count) из \(projectTasks.count)")
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Text("\(Int(progress * 100))%")
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(projectTint)
                    .contentTransition(.numericText())
            }
            ProjectProgressBar(progress: progress, tint: projectTint)
        }
        .animation(.smooth(duration: 0.3), value: progress)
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
                    removesFromProject: true,
                    projectTint: projectTint
                )
                .listRowInsets(EdgeInsets())
            }
        }
        .daylineList()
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

// The cover is independent of the title and controls so an image can replace the gradient.
private struct ProjectCover: View {
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let diameter = max(proxy.size.width * 0.68, proxy.size.height * 1.65)
            ZStack {
                LinearGradient(colors: [tint.opacity(0.09), tint.opacity(0.25)],
                               startPoint: .bottomLeading, endPoint: .topTrailing)
                ForEach(0..<3, id: \.self) { index in
                    let size = diameter * (1 - 0.22 * CGFloat(index))
                    Circle()
                        .fill(tint.opacity(0.055))
                        .strokeBorder(tint.opacity(0.13), lineWidth: 1)
                        .frame(width: size, height: size)
                        .position(x: proxy.size.width * 0.92, y: -proxy.size.height * 0.12)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
    }
}
