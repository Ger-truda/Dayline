import SwiftUI

struct ProjectsView: View {
    @EnvironmentObject private var taskViewModel: TaskViewModel
    @EnvironmentObject private var viewModel: ProjectsViewModel

    @State private var isShowingEditor = false
    @State private var projectToDelete: Project?
    @State private var projectToEdit: Project?

    let onTaskSelected: (Task?) -> Void
    let selectedTask: Task?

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

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .padding(24)
        .sheet(isPresented: $isShowingEditor) {
            ProjectEditorView { project in
                viewModel.saveProject(project)
            }
        }
        .sheet(item: $projectToEdit) { project in
            ProjectEditorView(existingProject: project) { updatedProject in
                viewModel.saveProject(updatedProject)
            }
        }
        .confirmationDialog(
            "Удалить проект?",
            isPresented: isShowingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Удалить проект", role: .destructive) {
                if let project = projectToDelete {
                    viewModel.deleteProject(project)
                }

                projectToDelete = nil
            }
        } message: {
            Text("Задачи проекта будут возвращены во Входящие.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("Проекты")
                    .font(.system(size: 34, weight: .bold))

                Text("\(viewModel.projects.count) проектов")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isShowingEditor = true
            } label: {
                Label("Новый проект", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Project List

    private var projectList: some View {
        NavigationStack {
            List {
                ForEach(viewModel.projects) { project in
                    NavigationLink {
                        ProjectDetailView(
                            project: project,
                            onTaskSelected: onTaskSelected
                        )
                    } label: {
                        projectRow(project)
                    }
                    .contextMenu {
                        Button {
                            projectToEdit = project
                        } label: {
                            Label("Редактировать", systemImage: "pencil")
                        }

                        Divider()

                        Button(role: .destructive) {
                            projectToDelete = project
                        } label: {
                            Label("Удалить проект", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .background(.clear)
        }
    }

    // MARK: - Project Row

    private func projectRow(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "folder.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)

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

                if let progress = projectProgress(for: project) {
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let progress = projectProgress(for: project) {
                ProgressView(value: progress)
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

    private var isShowingDeleteConfirmation: Binding<Bool> {
        Binding(
            get: {
                projectToDelete != nil
            },
            set: { isPresented in
                if !isPresented {
                    projectToDelete = nil
                }
            }
        )
    }
}
