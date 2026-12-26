import SwiftUI

struct ProjectsView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.daylineAccent) private var accent
    @EnvironmentObject private var taskViewModel: TaskViewModel
    @EnvironmentObject private var viewModel: ProjectsViewModel

    @AppStorage("projects.showsGrid") private var showsGrid = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: DaylineSpacing.section) {
            header

            if viewModel.projects.isEmpty {
                ContentUnavailableView(
                    "Пока нет проектов",
                    systemImage: "folder",
                    description: Text("Создай свой первый проект")
                )
                .daylineEmptyState()
            } else if showsGrid {
                projectGrid
            } else {
                projectList
            }
        }
        .padding(DaylineSpacing.page)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: showsGrid)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: DaylineSpacing.inline) {
            VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
                Text("Проекты")
                    .font(.system(size: 34, weight: .bold))

                Text("Всего: \(viewModel.projects.count)")
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            HStack(spacing: 0) {
                modeButton(grid: false, title: "Список", icon: "list.bullet")
                modeButton(grid: true, title: "Карточки", icon: "square.grid.2x2")
            }
            .padding(DaylineSpacing.inline)
            .glassEffect(.regular, in: Capsule())
        }
    }

    private func modeButton(grid: Bool, title: String, icon: String) -> some View {
        let active = showsGrid == grid
        return Button {
            showsGrid = grid
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(active ? accent : .secondary)
                .frame(width: 38, height: 34)
                .background(active ? accent.opacity(0.16) : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(active ? .isSelected : [])
        .help(title)
    }

    private var projectGrid: some View {
        GeometryReader { proxy in
            let count = Self.columnCount(for: proxy.size.width)
            let columns = Array(repeating: GridItem(.flexible(), spacing: DaylineSpacing.section), count: count)
            ScrollView {
                LazyVGrid(columns: columns, spacing: DaylineSpacing.section) {
                    ForEach(viewModel.projects) { project in
                        Button {
                            viewModel.selectedProjectID = project.id
                        } label: {
                            ProjectCard(project: project, progress: projectProgress(for: project))
                        }
                        .buttonStyle(PressStyle())
                        .contextMenu { ProjectActions(project: project) }
                        .help(project.name)
                    }
                }
            }
        }
    }

    static func columnCount(for width: CGFloat) -> Int {
        min(4, max(1, Int((width + DaylineSpacing.section) / (132 + DaylineSpacing.section))))
    }

    // MARK: - Project List

    private var projectList: some View {
        List(viewModel.projects) { project in
            Button {
                viewModel.selectedProjectID = project.id
            } label: {
                projectRow(project)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .contextMenu { ProjectActions(project: project) }
            .listRowInsets(EdgeInsets())
        }
        .daylineList()
    }

    // MARK: - Project Row

    private func projectRow(_ project: Project) -> some View {
        let progress = projectProgress(for: project)
        let tint = ProjectPalette.tint(project.color, scheme: scheme, fallback: accent)
        return VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
            HStack(spacing: DaylineSpacing.section) {
                ProjectBadge(icon: project.icon, color: project.color, progress: progress, size: 34)

                VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
                    Text(project.name)

                    if let description = project.description,
                       !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)

                if progress == 1 {
                    Label("Завершён", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(tint)
                } else if let progress {
                    Text("\(Int(progress * 100))%").foregroundStyle(tint)
                } else {
                    Text("Нет задач").foregroundStyle(.secondary)
                }
            }

            if let progress {
                ProjectProgressBar(progress: progress, tint: tint)
            }
        }
        .padding(.horizontal, DaylineSpacing.section)
        .padding(.vertical, DaylineSpacing.inline)
    }

    // MARK: - Helpers

    private func projectProgress(for project: Project) -> Double? {
        PlanningRules.projectProgress(
            projectId: project.id,
            tasks: taskViewModel.tasks
        )
    }

}

struct ProjectCard: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.daylineAccent) private var accent
    @State private var hovering = false

    let project: Project
    let progress: Double?

    var body: some View {
        let tint = ProjectPalette.tint(project.color, scheme: scheme, fallback: accent)
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        shape
            .fill(.regularMaterial)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                shape.fill(LinearGradient(
                    colors: [tint.opacity(hovering ? 0.18 : 0.1), tint.opacity(0.025)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
            }
            .overlay {
                GeometryReader { proxy in
                    let side = proxy.size.width
                    let inset = side < 144 ? DaylineSpacing.inline : DaylineSpacing.section
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        ProjectBadge(icon: project.icon, color: project.color, size: min(64, side * 0.32))
                        Text(project.name)
                            .font(.system(size: min(17, side * 0.105), weight: .semibold, design: .rounded))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2, reservesSpace: true)
                            .minimumScaleFactor(0.85)
                            .padding(.top, DaylineSpacing.inline)
                        Spacer(minLength: 0)
                        ProjectProgressBar(progress: progress ?? 0, tint: tint)
                    }
                    .padding(inset)
                }
            }
            .overlay {
                shape.strokeBorder(tint.opacity(hovering ? 0.45 : 0.14))
            }
            .contentShape(shape)
            .onHover { hovering = $0 }
            .animation(.easeInOut(duration: 0.16), value: hovering)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(project.name)
            .accessibilityValue(progress.map { "\(Int($0 * 100))%" } ?? "Нет задач")
    }
}

struct ProjectActions: View {
    @EnvironmentObject private var projects: ProjectsViewModel
    let project: Project

    var body: some View {
        Button {
            projects.projectToEdit = project
        } label: {
            Label("Редактировать проект", systemImage: "pencil")
        }
        Button(role: .destructive) {
            projects.projectToDelete = project
        } label: {
            Label("Удалить проект", systemImage: "trash")
        }
    }
}

struct ProjectDialogs: ViewModifier {
    @ObservedObject var projects: ProjectsViewModel
    let tasks: TaskViewModel
    @Binding var selection: NavigationItem

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $projects.isCreating) {
                ProjectEditorView { project in
                    guard projects.saveProject(project) else { return false }
                    selection = .projects
                    projects.selectedProjectID = project.id
                    return true
                }
            }
            .sheet(item: $projects.projectToEdit) { project in
                ProjectEditorView(existingProject: project, onSave: projects.saveProject)
            }
            .alert("Удалить проект?", isPresented: Binding(
                get: { projects.projectToDelete != nil },
                set: { if !$0 { projects.projectToDelete = nil } }
            ), presenting: projects.projectToDelete) { project in
                Button("Удалить", role: .destructive) {
                    projects.deleteProject(project, tasks: tasks)
                }
                Button("Отмена", role: .cancel) {}
            } message: { project in
                Text("Задачи проекта «\(project.name)» вернутся во Входящие вместе с подзадачами.")
            }
    }
}
