import SwiftUI

struct ProjectEditorView: View {

    @EnvironmentObject private var projects: ProjectsViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var description: String

    let existingProject: Project?
    let onSave: (Project) -> Bool

    init(
        existingProject: Project? = nil,
        onSave: @escaping (Project) -> Bool
    ) {
        self.existingProject = existingProject
        self.onSave = onSave

        _name = State(initialValue: existingProject?.name ?? "")
        _description = State(
            initialValue: existingProject?.description ?? ""
        )
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isEditing: Bool {
        existingProject != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            Text(isEditing ? "Редактировать проект" : "Новый проект")
                .font(.title)
                .fontWeight(.semibold)

            Form {
                TextField("Название проекта", text: $name)

                TextField(
                    "Описание",
                    text: $description,
                    axis: .vertical
                )
                .lineLimit(3...5)
            }

            if let error = projects.errorMessage {
                Text(error).foregroundStyle(.red)
            }

            HStack {
                Spacer()

                Button("Отмена") {
                    dismiss()
                }
                .buttonStyle(.glass)

                Button(isEditing ? "Сохранить" : "Создать") {
                    saveProject()
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
        }
        .padding(24)
        .frame(minWidth: 300, idealWidth: 390, maxWidth: 420)
    }

    private func saveProject() {
        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let trimmedDescription = description.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let project = Project(
            id: existingProject?.id ?? UUID(),
            name: trimmedName,
            description: trimmedDescription.isEmpty
                ? nil
                : trimmedDescription,
            color: existingProject?.color
        )

        if onSave(project) { dismiss() }
    }
}
