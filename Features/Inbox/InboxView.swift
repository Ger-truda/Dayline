import SwiftUI

struct InboxQuery {
    enum Filter: String, CaseIterable {
        case all = "Все"
        case active = "В работе"
        case completed = "Выполненные"
        case unscheduled = "Без даты"
        case scheduled = "С датой"
    }

    enum Sort: String, CaseIterable {
        case title = "По названию"
        case date = "По дате"
        case priority = "По приоритету"
    }

    var filter: Filter = .all
    var sort: Sort = .title

    func results(in tasks: [Task]) -> [Task] {
        tasks.filter { task in
            guard task.projectId == nil else { return false }
            switch filter {
            case .all: return true
            case .active: return !task.isCompleted
            case .completed: return task.isCompleted
            case .unscheduled: return task.plannedDate == nil
            case .scheduled: return task.plannedDate != nil
            }
        }.sorted { lhs, rhs in
            if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
            switch sort {
            case .date:
                let first = lhs.plannedDate.map { Calendar.current.startOfDay(for: $0) }
                let second = rhs.plannedDate.map { Calendar.current.startOfDay(for: $0) }
                if first != second { return (first ?? .distantFuture) < (second ?? .distantFuture) }
            case .priority:
                if lhs.priority != rhs.priority { return rank(lhs.priority) > rank(rhs.priority) }
            case .title: break
            }
            let order = lhs.title.localizedStandardCompare(rhs.title)
            return order == .orderedSame ? lhs.id.uuidString < rhs.id.uuidString : order == .orderedAscending
        }
    }

    private func rank(_ priority: TaskPriority?) -> Int {
        switch priority {
        case .high: 3
        case .medium: 2
        case .low: 1
        case nil: 0
        }
    }
}

struct InboxView: View {
    @EnvironmentObject private var viewModel: TaskViewModel
    @State private var query = InboxQuery()
    @State private var title = ""
    @FocusState private var inputFocused: Bool

    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    var body: some View {
        let tasks = query.results(in: viewModel.tasks)
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Входящие").font(.largeTitle.bold())
                Spacer()
                Button { onTaskSelected(nil) } label: {
                    Label("Новая задача", systemImage: "plus")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderedProminent)
                .help("Открыть полный редактор задачи")
            }

            HStack {
                TextField("Быстро добавить задачу", text: $title)
                    .textFieldStyle(.plain)
                    .focused($inputFocused)
                    .onSubmit(addTask)
                Button(action: addTask) {
                    Label("Добавить", systemImage: "return")
                        .labelStyle(.iconOnly)
                }
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .help("Добавить во Входящие (Return)")
            }
            .padding(10)
            .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))

            HStack {
                Picker("Фильтр", selection: $query.filter) {
                    ForEach(InboxQuery.Filter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
                Text(tasks.count, format: .number)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Spacer()
                Menu {
                    Picker("Сортировка", selection: $query.sort) {
                        ForEach(InboxQuery.Sort.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                } label: {
                    Label("Сортировка", systemImage: "arrow.up.arrow.down")
                        .labelStyle(.iconOnly)
                }
                .fixedSize()
                .help(query.sort.rawValue)
            }

            if tasks.isEmpty && query.filter != .all {
                ContentUnavailableView {
                    Label("Нет совпадений", systemImage: "line.3.horizontal.decrease.circle")
                } actions: {
                    Button("Показать все") { query.filter = .all }
                }
            } else if tasks.isEmpty {
                ContentUnavailableView("Входящие пусты", systemImage: "tray",
                                       description: Text("Здесь хранятся задачи без проекта."))
            } else {
                taskList(tasks)
            }
        }
        .padding(24)
    }

    private func addTask() {
        guard viewModel.addInboxTask(title: title) else { return }
        title = ""
        if query.filter == .completed || query.filter == .scheduled { query.filter = .all }
        inputFocused = true
    }

    private func taskList(_ tasks: [Task]) -> some View {
        List {
            ForEach(tasks) { task in
                TaskRow(
                    task: task,
                    projects: nil,
                    onToggle: { viewModel.toggleTask(task) },
                    onEdit: { onTaskEdit(task) },
                    onDelete: { viewModel.pendingDeletion = [task] },
                    onSelect: { onTaskSelected(task) },
                    isSelected: selectedTask?.id == task.id,
                    showsScheduling: true
                )
            }
            .onDelete { offsets in
                viewModel.pendingDeletion = offsets.map { tasks[$0] }
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
    }
}
