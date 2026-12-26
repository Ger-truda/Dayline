import SwiftUI
import SwiftData
import Combine

@MainActor
final class ProjectsViewModel: ObservableObject {

    @Published private(set) var projects: [Project] = []
    @Published var errorMessage: String?

    @Published var selectedProjectID: UUID?
    @Published var isCreating = false
    @Published var projectToEdit: Project?
    @Published var projectToDelete: Project?

    var selectedProject: Project? {
        projects.first { $0.id == selectedProjectID }
    }

    private let repository: any DaylineRepository

    init(repository: any DaylineRepository) {
        self.repository = repository
    }

    // MARK: - Loading

    func loadProjects() {
        do {
            projects = try repository.fetchProjects().sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
            if selectedProjectID != nil && selectedProject == nil { selectedProjectID = nil }
            errorMessage = nil
        } catch {
            errorMessage = "Не удалось загрузить проекты: \(error.localizedDescription)"
        }
    }

    // MARK: - Saving

    @discardableResult
    func saveProject(_ project: Project) -> Bool {
        do {
            try repository.saveProject(project)
            loadProjects()
            return true
        } catch {
            errorMessage = "Не удалось сохранить проект: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Deletion

    func deleteProject(_ project: Project, tasks: TaskViewModel) {
        do {
            try repository.deleteProject(id: project.id)
            tasks.loadTasks()
            loadProjects()
        } catch {
            errorMessage = "Не удалось удалить проект: \(error.localizedDescription)"
        }
    }
}
