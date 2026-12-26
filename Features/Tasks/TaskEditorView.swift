
import SwiftUI


// MARK: - Task Editor

struct TaskEditorView: View {

    @EnvironmentObject private var projectsViewModel: ProjectsViewModel

    @State private var title = ""
    @State private var selectedSection: PlanningSection?
    @State private var selectedProjectId: UUID?

    @State private var selectedDate = Date.now
    @State private var hasPlannedDate = true

    @State private var tagsInput = ""
    
    @State private var description = ""

    let projectId: UUID?
    let existingTask: Task?

    let onSave: (Task) -> Void
    let onClose: () -> Void


    // MARK: Initialization

    init(
        projectId: UUID?,
        existingTask: Task? = nil,
        onSave: @escaping (Task) -> Void,
        onClose: @escaping () -> Void
    ) {

        self.projectId = projectId
        self.existingTask = existingTask
        self.onSave = onSave
        self.onClose = onClose

        _title = State(
            initialValue: existingTask?.title ?? ""
        )

        _selectedSection = State(
            initialValue: existingTask?.plannedSection
        )

        _selectedProjectId = State(
            initialValue: existingTask?.projectId ?? projectId
        )

        _selectedDate = State(
            initialValue: existingTask?.plannedDate ?? .now
        )

        _hasPlannedDate = State(
            initialValue: existingTask?.plannedDate != nil
        )

        _tagsInput = State(
            initialValue: existingTask?.tags.joined(separator: ", ") ?? ""
        )
        
        _description = State(
            initialValue: existingTask?.description ?? ""
        )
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
                            text: $title
                        )
                        .font(.system(size: 14))
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .frame(height: 42)
                        .background(fieldBackground())
                    }

                    // MARK: Description

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Описание")

                        TextEditor(text: $description)
                            .font(.system(size: 14))
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .frame(height: 100)
                            .background(fieldBackground())
                    }

                    // MARK: Project

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Проект")

                        HStack {
                            Picker(
                                "Проект",
                                selection: $selectedProjectId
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
                                isOn: $hasPlannedDate
                            )
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .labelsHidden()
                        }

                        if hasPlannedDate {
                            DatePicker(
                                "",
                                selection: $selectedDate,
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
                    .animation(.snappy(duration: 0.2), value: hasPlannedDate)

                    // MARK: Section

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Время дня")

                        HStack(spacing: 5) {
                            SectionSegment(
                                title: "Без секции",
                                iconName: "circle.dashed",
                                selectedIconName: "questionmark.circle.fill",
                                isSelected: selectedSection == nil
                            ) {
                                selectedSection = nil
                            }

                            SectionSegment(
                                title: "Утро",
                                iconName: "sunrise",
                                selectedIconName: "sunrise.fill",
                                isSelected: selectedSection == .morning
                            ) {
                                selectedSection = .morning
                            }

                            SectionSegment(
                                title: "День",
                                iconName: "sun.max",
                                selectedIconName: "sun.max.fill",
                                isSelected: selectedSection == .afternoon
                            ) {
                                selectedSection = .afternoon
                            }

                            SectionSegment(
                                title: "Вечер",
                                iconName: "moon",
                                selectedIconName: "moon.fill",
                                isSelected: selectedSection == .evening
                            ) {
                                selectedSection = .evening
                            }
                        }
                        .padding(4)
                        .background {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.primary.opacity(0.045))
                        }
                    }

                    // MARK: Tags

                    VStack(alignment: .leading, spacing: 9) {
                        fieldLabel("Теги")

                        TextField(
                            "Например: работа, личное",
                            text: $tagsInput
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
                    createTask()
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
                .help("Редактировать")
            }

        }
        .frame(maxWidth: 460, minHeight: 540)
    }


    // MARK: Field Components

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


    // MARK: Save

    private func createTask() {

        let trimmed = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmed.isEmpty else {
            return
        }

        let tags = tagsInput
            .split(separator: ",")
            .map {
                $0.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
            }
            .filter { !$0.isEmpty }

        var task: Task

        if let existingTask {
            task = existingTask
        } else {

            task = Task(
                title: trimmed,
                projectId: selectedProjectId,
                plannedDate: hasPlannedDate ? selectedDate : nil,
                plannedSection: selectedSection
            )
        }

        task.title = trimmed
        let trimmedDescription = description.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        task.description = trimmedDescription.isEmpty ? nil : description
        task.plannedDate = hasPlannedDate ? selectedDate : nil
        task.plannedSection = selectedSection
        task.projectId = selectedProjectId
        task.tags = tags

        onSave(task)
    }
}
