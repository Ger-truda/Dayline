import Foundation

@MainActor
protocol DaylineRepository {

    // MARK: - Tasks

    func fetchTasks() throws -> [Task]

    func saveTask(_ task: Task) throws

    func moveTask(id: UUID, to projectID: UUID?) throws

    func deleteTask(id: UUID) throws


    // MARK: - Projects

    func fetchProjects() throws -> [Project]

    func saveProject(_ project: Project) throws

    func deleteProject(id: UUID) throws
}
