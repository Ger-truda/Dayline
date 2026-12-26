import AppKit
import SwiftUI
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

    func testEmptyScreensFillAvailableSpace() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let tasks = TaskViewModel(repository: repository)
        let projects = ProjectsViewModel(repository: repository)
        let screens = [
            AnyView(ProjectsView()),
            AnyView(InboxView(onTaskSelected: { _ in }, onTaskEdit: { _ in }, selectedTask: nil)),
            AnyView(DebtView(onTaskSelected: { _ in }, onTaskEdit: { _ in }, selectedTask: nil))
        ]

        for screen in screens {
            let host = NSHostingController(rootView: screen.environmentObject(tasks).environmentObject(projects))
            for width: CGFloat in [390, 1250] {
                let size = CGSize(width: width, height: 680)
                XCTAssertEqual(host.sizeThatFits(in: size), size)
            }
        }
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

    func testDraftRoundTripAndClearingOptionalFields() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let project = Project(name: "Work")
        try repository.saveProject(project)
        var draft = TaskDraft(nil)
        draft.title = "  " + String(repeating: "Задача ", count: 40)
        draft.description = String(repeating: "Описание\n", count: 500)
        draft.priority = .high
        draft.selectedProjectId = project.id
        draft.hasPlannedDate = true
        draft.selectedDate = Date(timeIntervalSince1970: 1_800_000_000)
        draft.selectedSection = .afternoon
        draft.tagsInput = " дом, , работа, дом "
        let task = try XCTUnwrap(draft.task(updating: nil))
        try repository.saveTask(task)

        func readTask() throws -> Task {
            let reader = SwiftDataDaylineRepository(context: ModelContext(container))
            return try XCTUnwrap(reader.fetchTasks().first)
        }

        let saved = try readTask()
        XCTAssertEqual(saved.title, draft.title.trimmingCharacters(in: .whitespacesAndNewlines))
        XCTAssertEqual(saved.description, draft.description)
        XCTAssertEqual(saved.plannedDate, draft.selectedDate)
        XCTAssertEqual(saved.plannedSection, .afternoon)
        XCTAssertEqual(saved.priority, .high)
        XCTAssertEqual(saved.projectId, project.id)
        XCTAssertEqual(saved.tags, ["дом", "работа"])

        var edit = TaskDraft(saved)
        edit.title = "Updated"
        edit.description = "  "
        edit.priority = nil
        edit.hasPlannedDate = false
        edit.selectedSection = nil
        edit.selectedProjectId = nil
        edit.tagsInput = ""
        try repository.saveTask(XCTUnwrap(edit.task(updating: saved)))
        let updated = try readTask()
        XCTAssertEqual(updated.id, saved.id)
        XCTAssertEqual(updated.title, "Updated")
        XCTAssertNil(updated.description)
        XCTAssertNil(updated.priority)
        XCTAssertNil(updated.plannedDate)
        XCTAssertNil(updated.plannedSection)
        XCTAssertNil(updated.projectId)
        XCTAssertTrue(updated.tags.isEmpty)
    }

    func testDraftRejectsBlankTitleAndPreservesCompletion() throws {
        var task = Task(title: "Plan", subtasks: [Subtask(title: "Read")])
        var draft = TaskDraft(task)
        draft.title = " \n "
        XCTAssertNil(draft.task(updating: task))
        draft.title = "Updated"
        PlanningRules.complete(&task)
        let updated = try XCTUnwrap(draft.task(updating: task))
        XCTAssertTrue(updated.isCompleted)
        XCTAssertEqual(updated.subtasks.first?.id, task.subtasks.first?.id)
        XCTAssertEqual(updated.subtasks.first?.isCompleted, true)
    }

    func testDeletionRequiresConfirmationAndUsesOriginalSelection() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let model = TaskViewModel(repository: repository)
        let tasks = ["One", "Two", "Three"].map { Task(title: $0) }
        for task in tasks { XCTAssertTrue(model.saveTask(task)) }
        model.pendingDeletion = [tasks[0]]
        model.pendingDeletion = []
        XCTAssertEqual(try repository.fetchTasks().count, 3)
        model.pendingDeletion = [tasks[0], tasks[2]]
        model.confirmDeletion(model.pendingDeletion)
        XCTAssertTrue(model.pendingDeletion.isEmpty)
        XCTAssertEqual(model.tasks.map(\.id), [tasks[1].id])
    }

    func testDeletingAnyOfThreeEmptySubtasksKeepsLiveBindingsStable() {
        for removedIndex in 0..<3 {
            var draft = TaskDraft(nil)
            draft.title = "Plan"
            draft.subtasks = (0..<3).map { _ in Subtask(title: "") }
            let ids = draft.subtasks.map(\.id)
            let binding = Binding(get: { draft }, set: { draft = $0 })
            let fields = ids.map { binding[subtaskTitle: $0] }

            draft.removeSubtask(id: ids[removedIndex])
            XCTAssertEqual(draft.subtasks.count, 2)
            XCTAssertFalse(draft.canSave)
            XCTAssertEqual(fields[removedIndex].wrappedValue, "")
            fields[removedIndex].wrappedValue = "Late edit"
            XCTAssertTrue(draft.subtasks.allSatisfy { $0.title.isEmpty })

            let survivors = ids.indices.filter { $0 != removedIndex }
            for index in survivors {
                fields[index].wrappedValue = "Item \(index)"
            }
            XCTAssertEqual(draft.subtasks.map(\.id), survivors.map { ids[$0] })
            XCTAssertEqual(draft.subtasks.map(\.title), survivors.map { "Item \($0)" })
            XCTAssertTrue(draft.canSave)
            for id in ids { draft.removeSubtask(id: id) }
            XCTAssertTrue(draft.subtasks.isEmpty)
            XCTAssertTrue(fields.allSatisfy { $0.wrappedValue.isEmpty })
        }
    }

    func testSubtaskDraftValidationCancellationAndOrder() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        var draft = TaskDraft(nil)
        draft.title = "Trip"
        draft.subtasks = [Subtask(title: "  ")]
        XCTAssertFalse(draft.canSave)
        XCTAssertNil(draft.task(updating: nil))
        draft.subtasks = ["  Pack ", "Fly", "Rest"].map { Subtask(title: $0) }
        try repository.saveTask(XCTUnwrap(draft.task(updating: nil)))

        func readTask() throws -> Task {
            let reader = SwiftDataDaylineRepository(context: ModelContext(container))
            return try XCTUnwrap(reader.fetchTasks().first)
        }
        let saved = try readTask()
        XCTAssertEqual(saved.subtasks.map(\.title), ["Pack", "Fly", "Rest"])
        var edit = TaskDraft(saved)
        edit.subtasks.remove(at: 1)
        edit.subtasks[0].title = "Pack light"
        edit.subtasks.append(Subtask(title: "Return"))
        XCTAssertEqual(try readTask().subtasks.map(\.title), ["Pack", "Fly", "Rest"])
        try repository.saveTask(XCTUnwrap(edit.task(updating: saved)))
        let updated = try readTask()
        XCTAssertEqual(updated.subtasks.map(\.title), ["Pack light", "Rest", "Return"])
        XCTAssertEqual(updated.subtasks.map(\.id), edit.subtasks.map(\.id))
        XCTAssertEqual(try ModelContext(container).fetchCount(FetchDescriptor<SubtaskRecord>()), 3)
    }

    func testSubtaskToggleAndProjectProgress() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let model = TaskViewModel(repository: repository)
        let projectID = UUID()
        let item = Subtask(title: "Check")
        let task = Task(title: "Plan", projectId: projectID, subtasks: [item])
        XCTAssertTrue(model.saveTask(task))
        model.selectedTaskID = task.id
        model.toggleSubtask(id: item.id, in: task.id)
        XCTAssertEqual(model.selectedTask?.completedSubtaskCount, 1)
        XCTAssertEqual(model.selectedTask?.isCompleted, false)
        XCTAssertEqual(PlanningRules.projectProgress(projectId: projectID, tasks: model.tasks), 0)
        model.toggleTask(try XCTUnwrap(model.selectedTask))
        XCTAssertEqual(PlanningRules.projectProgress(projectId: projectID, tasks: model.tasks), 1)
        model.toggleSubtask(id: item.id, in: task.id)
        let reader = SwiftDataDaylineRepository(context: ModelContext(container))
        let saved = try XCTUnwrap(reader.fetchTasks().first)
        XCTAssertFalse(saved.isCompleted)
        XCTAssertEqual(saved.completedSubtaskCount, 0)
    }

    func testAddingPendingSubtaskReopensCompletedParent() throws {
        let task = Task(title: "Plan", isCompleted: true,
                        subtasks: [Subtask(title: "First", isCompleted: true)])
        var draft = TaskDraft(task)
        draft.subtasks[0].title = "Renamed"
        XCTAssertTrue(try XCTUnwrap(draft.task(updating: task)).isCompleted)
        draft.subtasks.append(Subtask(title: "Next"))
        let updated = try XCTUnwrap(draft.task(updating: task))
        XCTAssertFalse(updated.isCompleted)
        XCTAssertEqual(updated.completedSubtaskCount, 1)
    }

    func testProjectNavigationTracksRenameAndDeletion() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let projects = ProjectsViewModel(repository: repository)
        let tasks = TaskViewModel(repository: repository)
        var project = Project(name: "Inbox cleanup")
        XCTAssertTrue(projects.saveProject(project))
        projects.selectedProjectID = project.id
        project.name = "Planning"
        project.description = "Next week"
        XCTAssertTrue(projects.saveProject(project))
        XCTAssertEqual(projects.selectedProject?.name, "Planning")
        XCTAssertEqual(projects.selectedProject?.description, "Next week")
        XCTAssertEqual(projects.projects.count, 1)
        XCTAssertNil(PlanningRules.projectProgress(projectId: project.id, tasks: tasks.tasks))
        projects.deleteProject(project, tasks: tasks)
        XCTAssertNil(projects.selectedProjectID)
        XCTAssertTrue(projects.projects.isEmpty)
    }

    func testProjectTaskCreationMoveAndProgress() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let tasks = TaskViewModel(repository: repository)
        let first = Project(name: "First")
        let second = Project(name: "Second")
        try repository.saveProject(first)
        try repository.saveProject(second)
        var draft = TaskDraft(nil, defaultProjectID: first.id)
        draft.title = "Plan"
        draft.subtasks = [Subtask(title: "Read")]
        let created = try XCTUnwrap(draft.task(updating: nil))
        XCTAssertEqual(created.projectId, first.id)
        XCTAssertTrue(tasks.saveTask(created))
        tasks.selectedTaskID = created.id
        tasks.toggleTask(created)
        tasks.moveTask(id: created.id, to: second.id)
        XCTAssertNil(PlanningRules.projectProgress(projectId: first.id, tasks: tasks.tasks))
        XCTAssertEqual(PlanningRules.projectProgress(projectId: second.id, tasks: tasks.tasks), 1)
        XCTAssertEqual(tasks.selectedTask?.projectId, second.id)
        let reader = SwiftDataDaylineRepository(context: ModelContext(container))
        let moved = try XCTUnwrap(reader.fetchTasks().first)
        XCTAssertEqual(moved.projectId, second.id)
        XCTAssertEqual(moved.subtasks.first?.id, created.subtasks.first?.id)
        XCTAssertEqual(moved.completedSubtaskCount, 1)
        tasks.moveTask(id: created.id, to: UUID())
        XCTAssertNotNil(tasks.errorMessage)
        XCTAssertEqual(try repository.fetchTasks().first?.projectId, second.id)
        tasks.moveTask(id: created.id, to: nil)
        XCTAssertNil(tasks.selectedTask?.projectId)
        XCTAssertNil(tasks.errorMessage)
    }

    func testInboxFiltersAndSorting() {
        let early = Date(timeIntervalSince1970: 1_800_000_000)
        let late = early.addingTimeInterval(172_800)
        let tasks = [
            Task(title: "C", plannedDate: early, priority: .low),
            Task(title: "B", plannedDate: late, priority: .high),
            Task(title: "A", priority: .medium),
            Task(title: "D"),
            Task(title: "0", isCompleted: true, plannedDate: early, priority: .high),
            Task(title: "Outside", projectId: UUID(), plannedDate: early)
        ]
        func names(_ filter: InboxQuery.Filter, _ sort: InboxQuery.Sort = .title) -> [String] {
            InboxQuery(filter: filter, sort: sort).results(in: tasks).map(\.title)
        }
        XCTAssertEqual(names(.all), ["A", "B", "C", "D", "0"])
        XCTAssertEqual(names(.active), ["A", "B", "C", "D"])
        XCTAssertEqual(names(.completed), ["0"])
        XCTAssertEqual(names(.scheduled), ["B", "C", "0"])
        XCTAssertEqual(names(.unscheduled), ["A", "D"])
        XCTAssertEqual(names(.all, .date), ["C", "B", "A", "D", "0"])
        XCTAssertEqual(names(.all, .priority), ["B", "A", "C", "D", "0"])
    }

    func testQuickEntryRejectsEmptyInputAndReportsWriteFailure() {
        let model = TaskViewModel(repository: FailingRepository())
        XCTAssertFalse(model.addInboxTask(title: "  \n"))
        XCTAssertNil(model.errorMessage)
        XCTAssertFalse(model.addInboxTask(title: "Read"))
        XCTAssertNotNil(model.errorMessage)
        XCTAssertTrue(model.tasks.isEmpty)
    }

    func testInboxSurvivesReopeningSchedulingAndProjectTransfer() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        func openStore() throws -> ModelContainer {
            try ModelContainer(for: TaskRecord.self, SubtaskRecord.self, ProjectRecord.self,
                               configurations: ModelConfiguration(url: folder.appendingPathComponent("Inbox.store")))
        }
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let id = try autoreleasepool {
            let store = try openStore()
            let model = TaskViewModel(repository: SwiftDataDaylineRepository(context: store.mainContext))
            XCTAssertTrue(model.addInboxTask(title: "  Read  "))
            let task = try XCTUnwrap(model.tasks.first)
            XCTAssertEqual(task.title, "Read")
            XCTAssertNil(task.projectId)
            XCTAssertNil(task.plannedDate)
            model.scheduleTask(id: task.id, for: date)
            model.toggleTask(try XCTUnwrap(model.tasks.first))
            return task.id
        }
        let store = try openStore()
        let repository = SwiftDataDaylineRepository(context: store.mainContext)
        let model = TaskViewModel(repository: repository)
        model.loadTasks()
        let saved = try XCTUnwrap(InboxQuery().results(in: model.tasks).first)
        XCTAssertEqual(saved.id, id)
        XCTAssertTrue(saved.isCompleted)
        XCTAssertEqual(saved.plannedDate, Calendar.current.startOfDay(for: date))
        model.scheduleTask(id: id, for: nil)
        XCTAssertNil(try XCTUnwrap(model.tasks.first).plannedDate)
        let project = Project(name: "Work")
        try repository.saveProject(project)
        model.moveTask(id: id, to: project.id)
        XCTAssertTrue(InboxQuery().results(in: model.tasks).isEmpty)
        model.moveTask(id: id, to: nil)
        XCTAssertEqual(InboxQuery().results(in: model.tasks).first?.id, id)
    }

    func testDayPlanUsesLocalBoundariesOnShortDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2025, month: 3, day: 9)))
        let next = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: start))
        XCTAssertEqual(next.timeIntervalSince(start), 23 * 3600)
        let tasks = [
            Task(title: "Yesterday", plannedDate: start.addingTimeInterval(-1)),
            Task(title: "First", plannedDate: start, plannedSection: .morning),
            Task(title: "Last", isCompleted: true, plannedDate: next.addingTimeInterval(-1)),
            Task(title: "Tomorrow", plannedDate: next),
            Task(title: "No date", plannedSection: .evening)
        ]
        let plan = PlanningRules.tasks(on: start.addingTimeInterval(3600), from: tasks, calendar: calendar)
        XCTAssertEqual(plan.map(\.title), ["First", "Last"])
        XCTAssertNil(plan.last?.plannedSection)
        XCTAssertEqual(PlanningRules.tasks(on: next, from: tasks, calendar: calendar).map(\.title), ["Tomorrow"])
    }

    func testDayDefaultsOnlyApplyToNewTasks() throws {
        let day = Calendar.current.startOfDay(for: .now)
        for section in PlanningSection.allCases {
            var draft = TaskDraft(nil, defaultDate: day, defaultSection: section)
            draft.title = "New"
            let saved = try XCTUnwrap(draft.task(updating: nil))
            XCTAssertEqual(saved.plannedDate, day)
            XCTAssertEqual(saved.plannedSection, section)
        }
        let existing = Task(title: "Inbox")
        let edit = TaskDraft(existing, defaultDate: day, defaultSection: .morning)
        let result = try XCTUnwrap(edit.task(updating: existing))
        XCTAssertNil(result.plannedDate)
        XCTAssertNil(result.plannedSection)
    }

    func testReplanningOverdueTaskPreservesDetails() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let model = TaskViewModel(repository: repository)
        let today = Calendar.current.startOfDay(for: .now)
        let yesterday = today.addingTimeInterval(-1)
        let project = Project(name: "Work")
        try repository.saveProject(project)
        let task = Task(title: "Prepare", projectId: project.id, plannedDate: yesterday,
                        plannedSection: .morning, priority: .high, tags: ["A"],
                        subtasks: [Subtask(title: "Read", isCompleted: true)])
        XCTAssertTrue(model.saveTask(task))
        model.selectedTaskID = task.id
        XCTAssertEqual(PlanningRules.overdueTasks(from: model.tasks, today: today).map(\.id), [task.id])
        model.scheduleTask(id: task.id, for: today.addingTimeInterval(3600))
        XCTAssertTrue(PlanningRules.overdueTasks(from: model.tasks, today: today).isEmpty)
        XCTAssertEqual(model.selectedTask?.plannedSection, .morning)
        model.moveTask(id: task.id, toSection: .evening)
        let reader = SwiftDataDaylineRepository(context: ModelContext(container))
        let moved = try XCTUnwrap(PlanningRules.tasks(on: today, from: reader.fetchTasks()).first)
        XCTAssertEqual(moved.id, task.id)
        XCTAssertEqual(moved.plannedDate, today)
        XCTAssertEqual(moved.plannedSection, .evening)
        XCTAssertEqual(moved.projectId, project.id)
        XCTAssertEqual(moved.priority, .high)
        XCTAssertEqual(moved.tags, task.tags)
        XCTAssertEqual(moved.completedSubtaskCount, 1)
        model.moveTask(id: task.id, toSection: nil)
        XCTAssertNil(model.selectedTask?.plannedSection)
        XCTAssertEqual(model.selectedTask?.plannedDate, today)
        model.scheduleTask(id: task.id, for: nil)
        XCTAssertTrue(PlanningRules.tasks(on: today, from: model.tasks).isEmpty)
        XCTAssertEqual(model.selectedTask?.id, task.id)
    }

    func testDebtAtMidnightExcludesCompletedAndUndatedTasks() {
        let midnight = Calendar.current.startOfDay(for: .now)
        let before = midnight.addingTimeInterval(-1)
        let tasks = [
            Task(title: "Open", plannedDate: before),
            Task(title: "Done", isCompleted: true, plannedDate: before),
            Task(title: "Next", plannedDate: midnight),
            Task(title: "Unscheduled")
        ]
        XCTAssertTrue(PlanningRules.overdueTasks(from: tasks, today: before).isEmpty)
        XCTAssertEqual(PlanningRules.overdueTasks(from: tasks, today: midnight).map(\.title), ["Open"])
    }

    func testCompactLayoutUsesOverlays() {
        let compact = PanelLayout(width: 390, hasContext: true)
        XCTAssertTrue(compact.compact)
        XCTAssertFalse(compact.sidebarFits)
        XCTAssertFalse(compact.contextFits)
        XCTAssertEqual(compact.contextWidth, 390)
        XCTAssertLessThan(compact.sidebarWidth, compact.width)
    }

    func testLayoutMakesSpaceForEditorBeforePinningSidebar() {
        XCTAssertTrue(PanelLayout(width: 820, hasContext: false).sidebarFits)
        let medium = PanelLayout(width: 820, hasContext: true)
        XCTAssertFalse(medium.sidebarFits)
        XCTAssertTrue(medium.contextFits)
        let wide = PanelLayout(width: 1250, hasContext: true)
        XCTAssertTrue(wide.sidebarFits)
        XCTAssertTrue(wide.contextFits)
        for width in stride(from: 350, through: 1400, by: 1) {
            let layout = PanelLayout(width: CGFloat(width), hasContext: true)
            let left = layout.sidebarFits ? layout.sidebarFootprint : 0
            let right = layout.contextFits ? layout.contextWidth : 0
            XCTAssertGreaterThanOrEqual(layout.width - left - right, 350)
        }
    }

    func testAppearanceFollowsSystemOrOverridesIt() {
        XCTAssertNil(AppearanceMode.system.scheme)
        XCTAssertEqual(AppearanceMode.light.scheme, .light)
        XCTAssertEqual(AppearanceMode.dark.scheme, .dark)
    }

    func testMonthGridStartsMondayAndCoversLeapFebruary() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Moscow"))
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2024, month: 2, day: 29)))
        let grid = MonthGrid(containing: date, timeZone: calendar.timeZone)
        XCTAssertEqual(grid.days.count, 35)
        XCTAssertEqual(Set(grid.days).count, 35)
        XCTAssertEqual(calendar.component(.weekday, from: grid.days[0]), 2)
        XCTAssertEqual(calendar.component(.weekday, from: try XCTUnwrap(grid.days.last)), 1)
        XCTAssertEqual(grid.days[31], date)
        XCTAssertEqual(grid.days.filter { calendar.component(.month, from: $0) == 2 }.count, 29)
    }

    func testMonthGridCrossesYearWithoutSkippingFebruary() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31)))
        let december = MonthGrid(containing: date, timeZone: calendar.timeZone)
        let january = MonthGrid(containing: december.shifted(by: 1), timeZone: calendar.timeZone)
        XCTAssertEqual(calendar.component(.year, from: january.start), 2027)
        XCTAssertEqual(calendar.component(.month, from: january.start), 1)
        XCTAssertEqual(january.shifted(by: -1), december.start)
        let february = MonthGrid(containing: january.shifted(by: 1), timeZone: calendar.timeZone)
        XCTAssertEqual(february.days.first, february.start)
        XCTAssertEqual(february.days.count, 28)
        let may = MonthGrid(containing: february.shifted(by: 3), timeZone: calendar.timeZone)
        XCTAssertEqual(may.days.count, 42)
        XCTAssertEqual(calendar.component(.day, from: may.days[35]), 31)
        XCTAssertEqual(february.days.filter { calendar.component(.month, from: $0) == 2 }.count, 28)
    }

    func testDayPlanDropMovesDebtAndPreservesFieldsAcrossSections() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        let model = TaskViewModel(repository: repository)
        let day = Calendar.current.startOfDay(for: .now)
        let project = Project(name: "Travel")
        try repository.saveProject(project)
        let task = Task(title: "Pack", projectId: project.id, plannedDate: day.addingTimeInterval(-1),
                        plannedSection: .morning, priority: .medium, tags: ["Trip"],
                        subtasks: [Subtask(title: "Camera", isCompleted: true)])
        XCTAssertTrue(model.saveTask(task))
        model.selectedTaskID = task.id
        XCTAssertEqual(PlanningRules.overdueTasks(from: model.tasks, today: day).count, 1)
        XCTAssertTrue(PlanningRules.tasks(on: day, from: model.tasks).isEmpty)
        for section: PlanningSection? in [.morning, .afternoon, .evening, nil, nil] {
            XCTAssertTrue(model.placeTask(id: task.id, on: day, in: section))
            XCTAssertTrue(PlanningRules.overdueTasks(from: model.tasks, today: day).isEmpty)
            XCTAssertEqual(model.selectedTask?.plannedSection, section)
            let reader = SwiftDataDaylineRepository(context: ModelContext(container))
            let tasks = try reader.fetchTasks()
            XCTAssertEqual(tasks.count, 1)
            let saved = try XCTUnwrap(PlanningRules.tasks(on: day, from: tasks).first)
            XCTAssertEqual(saved.plannedSection, section)
            XCTAssertEqual(saved.plannedDate, day)
            XCTAssertEqual(saved.projectId, project.id)
            XCTAssertEqual(saved.priority, task.priority)
            XCTAssertEqual(saved.tags, task.tags)
            XCTAssertEqual(saved.subtasks.first?.id, task.subtasks.first?.id)
            XCTAssertEqual(saved.completedSubtaskCount, 1)
        }
    }

    func testDayPlanDropPreservesTimeAndIgnoresMissingTasks() throws {
        let container = try makeContainer()
        let model = TaskViewModel(repository: SwiftDataDaylineRepository(context: container.mainContext))
        let day = Calendar.current.startOfDay(for: .now)
        let task = Task(title: "Done", isCompleted: true, plannedDate: day.addingTimeInterval(3600))
        XCTAssertTrue(model.saveTask(task))
        XCTAssertTrue(model.placeTask(id: task.id, on: day, in: .evening))
        XCTAssertEqual(model.tasks.first?.plannedDate, task.plannedDate)
        XCTAssertEqual(model.tasks.first?.isCompleted, true)
        model.deleteTask(task)
        XCTAssertFalse(model.placeTask(id: task.id, on: day, in: .morning))
        XCTAssertTrue(model.tasks.isEmpty)
    }

    func testProjectAppearancePersistsAndCanBeReset() throws {
        let container = try makeContainer()
        let repository = SwiftDataDaylineRepository(context: container.mainContext)
        var project = Project(name: "Travel", color: "teal", icon: "airplane")
        func reload() throws -> Project {
            let reader = SwiftDataDaylineRepository(context: ModelContext(container))
            return try XCTUnwrap(reader.fetchProjects().first)
        }
        try repository.saveProject(project)
        XCTAssertEqual(try reload().icon, "airplane")
        XCTAssertEqual(try reload().color, "teal")
        project.icon = "camera"
        project.color = "purple"
        try repository.saveProject(project)
        XCTAssertEqual(try reload().icon, "camera")
        XCTAssertEqual(try reload().color, "purple")
        project.icon = nil
        project.color = nil
        try repository.saveProject(project)
        XCTAssertNil(try reload().icon)
        XCTAssertNil(try reload().color)
        XCTAssertEqual(try reload().id, project.id)
    }

    func testProjectSymbolsAreAvailable() {
        for icon in ProjectPalette.icons {
            XCTAssertNotNil(NSImage(systemSymbolName: icon.symbol, accessibilityDescription: nil), icon.symbol)
        }
    }

    func testProjectGridUsesUpToFourColumns() {
        XCTAssertEqual(ProjectsView.columnCount(for: 300), 2)
        XCTAssertEqual(ProjectsView.columnCount(for: 480), 3)
        XCTAssertEqual(ProjectsView.columnCount(for: 580), 4)
        XCTAssertEqual(ProjectsView.columnCount(for: 1600), 4)
    }

    func testSpacingUsesEightPointSteps() {
        let steps = [DaylineSpacing.inline, DaylineSpacing.section, DaylineSpacing.page,
                     DaylineSpacing.large, DaylineSpacing.actions]
        XCTAssertEqual(steps, [8, 16, 24, 32, 64])
        let layout = PanelLayout(width: 1250, hasContext: true)
        XCTAssertEqual(layout.sidebarFootprint - layout.sidebarWidth, 2 * DaylineSpacing.inline)
        XCTAssertEqual(layout.contextWidth.truncatingRemainder(dividingBy: 8), 0)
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
    func moveTask(id: UUID, to projectID: UUID?) throws { throw Failure() }
    func deleteTask(id: UUID) throws { throw Failure() }
    func fetchProjects() throws -> [Project] { throw Failure() }
    func saveProject(_ project: Project) throws { throw Failure() }
    func deleteProject(id: UUID) throws { throw Failure() }
}
