import SwiftUI

struct ProjectEditorView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""

    let onSave: (Project) -> Void

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Новый проект")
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

            HStack {
                Spacer()

                Button("Отмена") {
                    dismiss()
                }

                Button("Создать") {
                    createProject()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func createProject() {
        let project = Project(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil
                : description.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        onSave(project)
        dismiss()
    }
}
