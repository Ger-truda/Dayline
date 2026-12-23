import XCTest
@testable import Dayline

final class PlanningRulesTests: XCTestCase {

    // MARK: - Completion

    func testCompleteTaskCompletesAllSubtasks() {
        var task = Task(
            title: "Основная задача",
            subtasks: [
                Subtask(title: "Подзадача 1"),
                Subtask(title: "Подзадача 2")
            ]
        )

        PlanningRules.complete(&task)

        XCTAssertTrue(task.isCompleted)
        XCTAssertTrue(task.subtasks.allSatisfy { $0.isCompleted })
    }

    func testReopenTaskDoesNotReopenSubtasks() {
        var task = Task(
            title: "Основная задача",
            isCompleted: true,
            subtasks: [
                Subtask(title: "Подзадача", isCompleted: true)
            ]
        )

        PlanningRules.reopen(&task)

        XCTAssertFalse(task.isCompleted)
        XCTAssertTrue(task.subtasks[0].isCompleted)
    }

    // MARK: - Project Progress

    func testProjectProgressIsCalculatedCorrectly() {
        let projectId = UUID()

        let tasks = [
            Task(title: "Задача 1", isCompleted: true, projectId: projectId),
            Task(title: "Задача 2", isCompleted: false, projectId: projectId),
            Task(title: "Задача 3", isCompleted: true, projectId: projectId)
        ]

        let progress = PlanningRules.projectProgress(
            projectId: projectId,
            tasks: tasks
        )

        XCTAssertEqual(progress ?? -1, 2.0 / 3.0, accuracy: 0.001)
    }

    func testProjectProgressIsNilWhenNoTasksExist() {
        let projectId = UUID()

        let progress = PlanningRules.projectProgress(
            projectId: projectId,
            tasks: []
        )

        XCTAssertNil(progress)
    }
}
