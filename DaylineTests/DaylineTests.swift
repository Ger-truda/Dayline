import SwiftData
import XCTest
@testable import Dayline

@MainActor
final class DaylineTests: XCTestCase {
    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: TaskRecord.self, SubtaskRecord.self, ProjectRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    func testSelectedTaskTracksCompletionAndDeletion() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let model = TaskViewModel(repository: repository)
        let task = Task(title: "Plan", subtasks: [Subtask(title: "Read")])
        XCTAssertTrue(model.saveTask(task))
        model.selectedTaskID = task.id
        model.toggleTask(task)
        XCTAssertEqual(model.selectedTask?.isCompleted, true)
        XCTAssertEqual(model.selectedTask?.subtasks.first?.isCompleted, true)
        model.deleteTask(task)
        XCTAssertNil(model.selectedTaskID)
        XCTAssertEqual(try ModelContext(container).fetchCount(FetchDescriptor<SubtaskRecord>()), 0)
    }

    func testRemovingTaskFromProjectPreservesContent() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let model = TaskViewModel(repository: repository)
        let project = Project(name: "Work")
        try repository.saveProject(project)
        let task = Task(title: "Plan", projectId: project.id, subtasks: [Subtask(title: "Read")])
        try repository.saveTask(task)
        model.removeTaskFromProject(task)
        let reader = SwiftDataDaylineRepository(context: ModelContext(container))
        let saved = try XCTUnwrap(reader.fetchTasks().first)
        XCTAssertNil(saved.projectId)
        XCTAssertEqual(saved.id, task.id)
        XCTAssertEqual(saved.subtasks.first?.id, task.subtasks.first?.id)
        XCTAssertEqual(try reader.fetchProjects().first?.id, project.id)
    }

    func testDeletingProjectRefreshesOnlyAffectedTasks() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let projects = ProjectsViewModel(repository: repository)
        let tasks = TaskViewModel(repository: repository)
        let project = Project(name: "Work")
        let other = Project(name: "Home")
        XCTAssertTrue(projects.saveProject(project))
        XCTAssertTrue(projects.saveProject(other))
        let task = Task(title: "Plan", projectId: project.id)
        XCTAssertTrue(tasks.saveTask(task))
        XCTAssertTrue(tasks.saveTask(Task(title: "Read", projectId: other.id)))
        tasks.selectedTaskID = task.id
        projects.deleteProject(project, tasks: tasks)
        XCTAssertEqual(projects.projects.map(\.id), [other.id])
        XCTAssertEqual(tasks.tasks.count, 2)
        XCTAssertEqual(tasks.selectedTask?.id, task.id)
        XCTAssertNil(tasks.selectedTask?.projectId)
        XCTAssertEqual(tasks.tasks.compactMap(\.projectId), [other.id])
    }

    func testSubtaskUpdateReplacesRemovedRecords() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let retained = Subtask(title: "Read")
        var task = Task(title: "Plan", subtasks: [retained, Subtask(title: "Remove")])
        try repository.saveTask(task)
        let added = Subtask(title: "Write")
        task.subtasks = [Subtask(id: retained.id, title: "Done", isCompleted: true), added]
        try repository.saveTask(task)

        let context = ModelContext(container)
        let records = try context.fetch(FetchDescriptor<SubtaskRecord>())
        XCTAssertEqual(Set(records.map(\.id)), [retained.id, added.id])
        let updated = try XCTUnwrap(records.first { $0.id == retained.id })
        XCTAssertEqual(updated.title, "Done")
        XCTAssertTrue(updated.isCompleted)
        let saved = try XCTUnwrap(SwiftDataDaylineRepository(context: context).fetchTasks().first)
        XCTAssertEqual(Set(saved.subtasks.map(\.id)), [retained.id, added.id])
    }

    func testReadErrorsAreReported() {
        let tasks = TaskViewModel(repository: FailingRepository())
        let projects = ProjectsViewModel(repository: FailingRepository())
        tasks.loadTasks()
        projects.loadProjects()
        XCTAssertNotNil(tasks.errorMessage)
        XCTAssertNotNil(projects.errorMessage)
    }

    func testWriteFailureReportsErrorWithoutPublishingDraft() {
        let repository = FailingRepository()
        let tasks = TaskViewModel(repository: repository)
        let projects = ProjectsViewModel(repository: repository)
        XCTAssertFalse(tasks.saveTask(Task(title: "Draft")))
        XCTAssertNotNil(tasks.errorMessage)
        XCTAssertTrue(tasks.tasks.isEmpty)
        XCTAssertFalse(projects.saveProject(Project(name: "Draft")))
        XCTAssertNotNil(projects.errorMessage)
        XCTAssertTrue(projects.projects.isEmpty)
    }
}

@MainActor
private struct FailingRepository: DaylineRepository {
    struct Failure: Error {}
    func fetchTasks() throws -> [Task] { throw Failure() }
    func saveTask(_ task: Task) throws { throw Failure() }
    func deleteTask(id: UUID) throws { throw Failure() }
    func fetchProjects() throws -> [Project] { throw Failure() }
    func saveProject(_ project: Project) throws { throw Failure() }
    func deleteProject(id: UUID) throws { throw Failure() }
}
