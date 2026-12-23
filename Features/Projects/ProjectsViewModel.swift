import SwiftUI
import SwiftData
import Combine

@MainActor
final class ProjectsViewModel: ObservableObject {

    @Published private(set) var projects: [Project] = []
    @Published var errorMessage: String?

    private let repository: SwiftDataDaylineRepository

    init(context: ModelContext) {
        self.repository = SwiftDataDaylineRepository(context: context)
    }

    // MARK: - Loading

    func loadProjects() {
        do {
            projects = try repository.fetchProjects()
            errorMessage = nil
        } catch {
            errorMessage = "Не удалось загрузить проекты: \(error.localizedDescription)"
        }
    }

    // MARK: - Saving

    func saveProject(_ project: Project) {
        do {
            try repository.saveProject(project)
            loadProjects()
        } catch {
            errorMessage = "Не удалось сохранить проект: \(error.localizedDescription)"
        }
    }

    // MARK: - Deletion

    func deleteProject(_ project: Project) {
        do {
            try repository.deleteProject(id: project.id)
            loadProjects()
        } catch {
            errorMessage = "Не удалось удалить проект: \(error.localizedDescription)"
        }
    }
}
