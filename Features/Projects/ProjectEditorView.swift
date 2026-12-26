import SwiftUI

struct ProjectEditorView: View {

    @EnvironmentObject private var projects: ProjectsViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var description: String

    @State private var color: String?
    @State private var icon: String?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.daylineAccent) private var accent

    let existingProject: Project?
    let onSave: (Project) -> Bool

    init(
        existingProject: Project? = nil,
        onSave: @escaping (Project) -> Bool
    ) {
        self.existingProject = existingProject
        self.onSave = onSave

        _color = State(initialValue: existingProject?.color)
        _icon = State(initialValue: existingProject?.icon)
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
        VStack(alignment: .leading, spacing: DaylineSpacing.section) {

            HStack(spacing: DaylineSpacing.section) {
                ProjectBadge(icon: icon, color: color, progress: nil, size: 32)
                Text(isEditing ? "Редактировать проект" : "Новый проект")
                    .font(.title2.bold())
            }

            Form {
                TextField("Название проекта", text: $name)

                TextField(
                    "Описание",
                    text: $description,
                    axis: .vertical
                )
                .lineLimit(3...5)
            }

            stylePicker

            if let error = projects.errorMessage {
                Text(error).foregroundStyle(.red)
            }

            HStack(spacing: DaylineSpacing.inline) {
                Spacer(minLength: 0)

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
        .padding(DaylineSpacing.page)
        .frame(minWidth: 300, idealWidth: 390, maxWidth: 420)
    }

    private var stylePicker: some View {
        let tint = ProjectPalette.tint(color, scheme: scheme, fallback: accent)
        return VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
            Text("Цвет").font(.headline)
            HStack(spacing: 0) {
                ForEach(ProjectPalette.colors, id: \.key) { choice in
                    let selected = choice.key == color
                    Button { color = choice.key } label: {
                        Circle()
                            .fill(ProjectPalette.tint(choice.key, scheme: scheme, fallback: accent))
                            .frame(width: 24, height: 24)
                            .overlay {
                                if selected {
                                    Image(systemName: "checkmark").font(.caption.bold())
                                        .foregroundStyle(scheme == .dark ? .black : .white)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .contentShape(Rectangle())
                    }
                    .help(choice.name)
                    .accessibilityLabel(choice.name)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }

            Text("Иконка").font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: DaylineSpacing.inline), count: 6), spacing: DaylineSpacing.inline) {
                ForEach(ProjectPalette.icons, id: \.symbol) { choice in
                    let selected = (icon ?? "folder") == choice.symbol
                    Button { icon = choice.symbol } label: {
                        Image(systemName: choice.symbol)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(selected ? tint : .secondary)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(selected ? tint.opacity(0.16) : .primary.opacity(0.045),
                                        in: RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                    }
                    .help(choice.name)
                    .accessibilityLabel(choice.name)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .buttonStyle(PressStyle())
        .animation(.snappy(duration: 0.18), value: color)
        .animation(.snappy(duration: 0.18), value: icon)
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
            color: color,
            icon: icon
        )

        if onSave(project) { dismiss() }
    }
}
