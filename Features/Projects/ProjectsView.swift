import SwiftUI
import SwiftData

struct ProjectsView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var projects: [Project] = []
    @State private var tasks: [Task] = []
    @State private var errorMessage: String?
    @State private var isShowingEditor = false

    private var repository: SwiftDataDaylineRepository {
        SwiftDataDaylineRepository(context: modelContext)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            if projects.isEmpty {
                ContentUnavailableView(
                    "Пока нет проектов",
                    systemImage: "folder",
                    description: Text("Создай свой первый проект")
                )
            } else {
                NavigationStack {
                    List {
                        ForEach(projects) { project in
                            NavigationLink {
                                ProjectDetailView(
                                    project: project,
                                    context: modelContext
                                )
                            } label: {
                                projectRow(project)
                            }
                        }
                    }
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .padding()
        .onAppear {
            loadData()
        }
        .sheet(isPresented: $isShowingEditor) {
            ProjectEditorView { project in
                saveProject(project)
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Проекты")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("\(projects.count) проектов")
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
                    tasks: tasks
                ) {
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let progress = PlanningRules.projectProgress(
                projectId: project.id,
                tasks: tasks
            ) {
                ProgressView(value: progress)
            }
        }
        .padding(.vertical, 6)
    }

    private func loadData() {
        do {
            projects = try repository.fetchProjects()
            tasks = try repository.fetchTasks()
            errorMessage = nil
        } catch {
            errorMessage = "Не удалось загрузить данные: \(error.localizedDescription)"
        }
    }

    private func saveProject(_ project: Project) {
        do {
            try repository.saveProject(project)
            loadData()
        } catch {
            errorMessage = "Не удалось сохранить проект: \(error.localizedDescription)"
        }
    }
}
