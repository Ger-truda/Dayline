import SwiftUI

struct ProjectsView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.daylineAccent) private var accent
    @EnvironmentObject private var taskViewModel: TaskViewModel
    @EnvironmentObject private var viewModel: ProjectsViewModel

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            header

            if viewModel.projects.isEmpty {
                ContentUnavailableView(
                    "Пока нет проектов",
                    systemImage: "folder",
                    description: Text("Создай свой первый проект")
                )
            } else {
                projectList
            }

        }
        .padding(24)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("Проекты")
                    .font(.system(size: 34, weight: .bold))

                Text("Всего: \(viewModel.projects.count)")
                    .foregroundStyle(.secondary)
            }

            Spacer()


        }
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
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Project Row

    private func projectRow(_ project: Project) -> some View {
        let progress = projectProgress(for: project)
        let tint = ProjectPalette.tint(project.color, scheme: scheme, fallback: accent)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ProjectBadge(icon: project.icon, color: project.color, progress: progress, size: 34)

                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)

                    if let description = project.description,
                       !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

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
        .padding(.vertical, 6)
    }

    // MARK: - Helpers

    private func projectProgress(for project: Project) -> Double? {
        PlanningRules.projectProgress(
            projectId: project.id,
            tasks: taskViewModel.tasks
        )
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
