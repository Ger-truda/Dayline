import SwiftUI

struct ProjectsView: View {

    @EnvironmentObject private var taskViewModel: TaskViewModel
    @EnvironmentObject private var viewModel: ProjectsViewModel

    @State private var isShowingEditor = false
    @State private var projectToDelete: Project?
    @State private var projectToEdit: Project?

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

                NavigationStack {

                    List {
                        ForEach(viewModel.projects, id: \.id) { project in

                            NavigationLink {
                                ProjectDetailView(
                                    project: project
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
            isPresented: Binding(
                get: { projectToDelete != nil },
                set: {
                    if !$0 {
                        projectToDelete = nil
                    }
                }
            ),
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

                if let progress = PlanningRules.projectProgress(
                    projectId: project.id,
                    tasks: taskViewModel.tasks
                ) {
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let progress = PlanningRules.projectProgress(
                projectId: project.id,
                tasks: taskViewModel.tasks
            ) {
                ProgressView(value: progress)
            }
        }
        .padding(.vertical, 6)
    }
}
