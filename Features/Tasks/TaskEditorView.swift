import SwiftUI

struct TaskDraft {
    var title: String
    var description: String
    var selectedSection: PlanningSection?
    var selectedProjectId: UUID?
    var priority: TaskPriority?
    var selectedDate: Date
    var hasPlannedDate: Bool
    var tagsInput: String
    var subtasks: [Subtask]

    init(_ task: Task?, defaultProjectID: UUID? = nil,
         defaultDate: Date? = nil, defaultSection: PlanningSection? = nil) {
        subtasks = task?.subtasks ?? []
        title = task?.title ?? ""
        description = task?.description ?? ""
        selectedSection = task == nil ? defaultSection : task?.plannedSection
        selectedProjectId = task == nil ? defaultProjectID : task?.projectId
        priority = task?.priority
        let date = task == nil ? defaultDate : task?.plannedDate
        selectedDate = date ?? .now
        hasPlannedDate = date != nil
        tagsInput = task?.tags.joined(separator: ", ") ?? ""
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            subtasks.allSatisfy { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    func task(updating existing: Task?) -> Task? {
        guard canSave else { return nil }
        var task = existing ?? Task(title: title)
        task.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        task.description = description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? nil : description
        task.plannedDate = hasPlannedDate ? selectedDate : nil
        task.plannedSection = selectedSection
        task.projectId = selectedProjectId
        task.priority = priority
        // The parent can be completed from a list while this draft is open.
        let current = Dictionary(uniqueKeysWithValues: task.subtasks.map { ($0.id, $0.isCompleted) })
        let edited = subtasks.map { item in
            Subtask(id: item.id, title: item.title.trimmingCharacters(in: .whitespacesAndNewlines),
                    isCompleted: current[item.id] ?? item.isCompleted)
        }
        PlanningRules.updateSubtasks(edited, in: &task)
        var seen = Set<String>()
        task.tags = tagsInput.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
        return task
    }
}

struct TaskEditorView: View {
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @State private var draft: TaskDraft

    let existingTask: Task?
    let onSave: (Task) -> Void
    let onClose: () -> Void

    init(existingTask: Task?, defaultProjectID: UUID? = nil,
         defaultDate: Date? = nil, defaultSection: PlanningSection? = nil,
         onSave: @escaping (Task) -> Void, onClose: @escaping () -> Void) {
        self.existingTask = existingTask
        self.onSave = onSave
        self.onClose = onClose
        _draft = State(initialValue: TaskDraft(
            existingTask, defaultProjectID: defaultProjectID,
            defaultDate: defaultDate, defaultSection: defaultSection
        ))
    }

    // MARK: Body

    var body: some View {
        VStack(spacing: 0) {

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // MARK: Header

                    Text(
                        existingTask == nil
                            ? "Новая задача"
                            : "Редактирование задачи"
                    )
                    .font(.title2.bold())

                    // MARK: Title

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Название")

                        TextField(
                            "Что нужно сделать?",
                            text: $draft.title,
                            axis: .vertical
                        )
                        .font(.system(size: 14))
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .lineLimit(1...4)
                        .padding(.vertical, 10)
                        .frame(minHeight: 42)
                        .background(fieldBackground())
                    }

                    // MARK: Description

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Описание")

                        TextEditor(text: $draft.description)
                            .font(.system(size: 14))
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .frame(height: 100)
                            .background(fieldBackground())
                    }

                    subtaskEditor

                    // MARK: Project

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Проект")

                        HStack {
                            Picker(
                                "Проект",
                                selection: $draft.selectedProjectId
                            ) {
                                Text("Входящие")
                                    .tag(nil as UUID?)

                                ForEach(projectsViewModel.projects) { project in
                                    Text(project.name)
                                        .tag(project.id as UUID?)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(fieldBackground())
                    }

                    // MARK: Date

                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            fieldLabel("Дата")
                            Spacer()

                            Toggle(
                                "Запланировать",
                                isOn: $draft.hasPlannedDate
                            )
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .labelsHidden()
                        }

                        if draft.hasPlannedDate {
                            DatePicker(
                                "",
                                selection: $draft.selectedDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .environment(
                                \.locale,
                                Locale(identifier: "en_DK")
                            )
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 42)
                            .background(fieldBackground())
                            .transition(.opacity)
                        }
                    }
                    .animation(.snappy(duration: 0.2), value: draft.hasPlannedDate)

                    // MARK: Section

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Время дня")

                        HStack(spacing: 5) {
                            SectionSegment(
                                title: "Без секции",
                                iconName: "circle.dashed",
                                selectedIconName: "questionmark.circle.fill",
                                isSelected: draft.selectedSection == nil
                            ) {
                                draft.selectedSection = nil
                            }

                            SectionSegment(
                                title: "Утро",
                                iconName: "sunrise",
                                selectedIconName: "sunrise.fill",
                                isSelected: draft.selectedSection == .morning
                            ) {
                                draft.selectedSection = .morning
                            }

                            SectionSegment(
                                title: "День",
                                iconName: "sun.max",
                                selectedIconName: "sun.max.fill",
                                isSelected: draft.selectedSection == .afternoon
                            ) {
                                draft.selectedSection = .afternoon
                            }

                            SectionSegment(
                                title: "Вечер",
                                iconName: "moon",
                                selectedIconName: "moon.fill",
                                isSelected: draft.selectedSection == .evening
                            ) {
                                draft.selectedSection = .evening
                            }
                        }
                        .padding(4)
                        .background {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.primary.opacity(0.045))
                        }
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Приоритет")
                        Picker("Приоритет", selection: $draft.priority) {
                            Text("Без приоритета").tag(nil as TaskPriority?)
                            ForEach(TaskPriority.allCases) { priority in
                                Label(priority.title, systemImage: priority.systemImage)
                                    .tag(Optional(priority))
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // MARK: Tags

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Теги")

                        TextField(
                            "Например: работа, личное",
                            text: $draft.tagsInput
                        )
                        .font(.system(size: 14))
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .frame(height: 42)
                        .background(fieldBackground())

                        Text("Несколько тегов разделяй запятыми")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)

            Divider()

            // MARK: Actions

            HStack(spacing: 8) {

                Button {
                    if let task = draft.task(updating: existingTask) { onSave(task) }
                } label: {
                    Image(
                        systemName: "checkmark"
                    )
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(
                        .green
                    )
                    .frame(width: 48, height: 48)
                    .background(
                        Color.primary.opacity(0.06)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 9)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!draft.canSave)
                .help(
                    existingTask == nil
                        ? "Создать"
                        : "Сохранить"
                )

                Spacer()

                Button {
                    onClose()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 48, height: 48)
                        .background(
                            Color.primary.opacity(0.06)
                        )
                        .clipShape(
                            RoundedRectangle(cornerRadius: 9)
                        )
                }
                .buttonStyle(.plain)
                .help("Отменить изменения")
            }

        }
        .frame(maxWidth: 460, maxHeight: .infinity)
        .onChange(of: projectsViewModel.projects.map(\.id)) { _, ids in
            if let id = draft.selectedProjectId, !ids.contains(id) {
                draft.selectedProjectId = nil
            }
        }
        .onChange(of: existingTask?.plannedSection) { previous, current in
            if draft.selectedSection == previous { draft.selectedSection = current }
        }
        .onChange(of: existingTask?.plannedDate) { previous, current in
            let draftDate = draft.hasPlannedDate ? draft.selectedDate : nil
            guard draftDate == previous else { return }
            draft.hasPlannedDate = current != nil
            if let current { draft.selectedDate = current }
        }
        .onChange(of: existingTask?.projectId) { previous, current in
            if draft.selectedProjectId == previous { draft.selectedProjectId = current }
        }
    }


    // MARK: Field Components

    @FocusState private var focusedSubtask: UUID?

    private var subtaskEditor: some View {
        VStack(alignment: .leading, spacing: 9) {
            fieldLabel("Подзадачи")
            ForEach($draft.subtasks) { $item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    TextField("Название подзадачи", text: $item.title, axis: .vertical)
                        .lineLimit(1...4)
                        .textFieldStyle(.plain)
                        .focused($focusedSubtask, equals: item.id)
                        .padding(9)
                        .background(fieldBackground())
                    Button(role: .destructive) {
                        let id = item.id
                        draft.subtasks.removeAll { $0.id == id }
                    } label: {
                        Label("Удалить подзадачу", systemImage: "trash")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.plain)
                    .help("Удалить при сохранении задачи")
                }
            }

            if draft.subtasks.contains(where: { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                Text("Введи название или удали пустую подзадачу.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if existingTask?.isCompleted == true,
               draft.subtasks.contains(where: { item in
                   existingTask?.subtasks.contains { $0.id == item.id } == false
               }) {
                Text("Новая подзадача вернёт задачу в работу.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                let item = Subtask(title: "")
                draft.subtasks.append(item)
                focusedSubtask = item.id
            } label: {
                Label("Добавить подзадачу", systemImage: "plus.circle")
            }
            .buttonStyle(.borderless)
        }
    }

    private func fieldLabel(_ text: String) -> some View {

        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.secondary)
    }


    private func fieldBackground() -> some View {

        RoundedRectangle(cornerRadius: 12)
            .fill(Color.primary.opacity(0.045))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        Color.primary.opacity(0.09),
                        lineWidth: 1
                    )
            }
    }
}
