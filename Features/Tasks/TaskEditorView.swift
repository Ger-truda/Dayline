import SwiftUI

struct TaskEditorView: View {

    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject private var projectsViewModel: ProjectsViewModel

    @State private var title = ""
    @State private var selectedSection: PlanningSection?
    @State private var selectedProjectId: UUID?

    let projectId: UUID?
    let existingTask: Task?

    let onSave: (Task) -> Void
    
    init(
        projectId: UUID?,
        existingTask: Task? = nil,
        onSave: @escaping (Task) -> Void
    ) {
        self.projectId = projectId
        self.existingTask = existingTask
        self.onSave = onSave

        _title = State(initialValue: existingTask?.title ?? "")
        _selectedSection = State(
            initialValue: existingTask?.plannedSection
        )
        if let existingTask {
            _selectedProjectId = State(
                initialValue: existingTask.projectId
            )
        } else {
            _selectedProjectId = State(
                initialValue: projectId
            )
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {

            Text(existingTask == nil ? "Новая задача" : "Редактирование задачи")
                .font(.title2.bold())

            VStack(alignment: .leading, spacing: 8) {
                Text("Название")

                TextField("Что нужно сделать?", text: $title)
                    .textFieldStyle(.roundedBorder)
            }
            
            VStack(alignment: .leading, spacing: 8) {

                Text("Проект")

                Picker("Проект", selection: $selectedProjectId) {

                    Text("Входящие")
                        .tag(nil as UUID?)

                    ForEach(projectsViewModel.projects) { project in

                        Text(project.name)
                            .tag(project.id as UUID?)
                    }
                }
                .labelsHidden()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Время дня")

                Picker("Секция", selection: $selectedSection) {
                    Text("Без секции")
                        .tag(nil as PlanningSection?)

                    ForEach(PlanningSection.allCases) { section in
                        Text(section.title)
                            .tag(section as PlanningSection?)
                    }
                }
                .labelsHidden()
            }

            Spacer()

            HStack {
                Button("Отмена") {
                    dismiss()
                }

                Spacer()

                Button(existingTask == nil ? "Создать" : "Сохранить") {
                    createTask()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(maxWidth: 420, minHeight: 280)
    }

    private func createTask() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            return
        }

        var task: Task

        if let existingTask {
            task = existingTask
        } else {
            task = Task(
                title: trimmed,
                projectId: projectId,
                plannedDate: .now,
                plannedSection: selectedSection
            )
        }

        task.title = trimmed
        task.plannedSection = selectedSection
        task.projectId = selectedProjectId

        onSave(task)
        dismiss()
    }
}
