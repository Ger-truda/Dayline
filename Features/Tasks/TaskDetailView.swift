
import SwiftUI

struct TaskDetailView: View {

    let task: Task
    let projects: [Project]
    let onEdit: () -> Void
    let onToggle: () -> Void
    let onToggleSubtask: (UUID) -> Void
    let onDelete: () -> Void

    // MARK: - Project

    private var project: Project? {
        guard let projectId = task.projectId else {
            return nil
        }

        return projects.first { $0.id == projectId }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    titleSection
                        .textSelection(.enabled)
                    statusSection
                    Divider()
                    subtaskSection
                    informationSection
                    tagsSection
                    descriptionSection
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider()

            actionsSection
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }

    // MARK: - Title

    private var titleSection: some View {
        Text(task.title)
            .font(.system(size: 22, weight: .bold))
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Status

    private var statusSection: some View {
        HStack(spacing: 8) {
            Image(
                systemName: task.isCompleted
                    ? "checkmark.circle.fill"
                    : "circle"
            )
            .foregroundStyle(
                task.isCompleted ? .green : .secondary
            )

            Text(
                task.isCompleted
                    ? "Завершена"
                    : "Не завершена"
            )
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var subtaskSection: some View {
        if !task.subtasks.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Подзадачи").font(.headline)
                    Spacer()
                    Text("\(task.completedSubtaskCount) из \(task.subtasks.count)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ForEach(task.subtasks) { item in
                    Toggle(isOn: Binding(
                        get: { item.isCompleted },
                        set: { value in
                            if value != item.isCompleted { onToggleSubtask(item.id) }
                        }
                    )) {
                        Text(item.title)
                            .fixedSize(horizontal: false, vertical: true)
                            .strikethrough(item.isCompleted)
                    }
                    .toggleStyle(.checkbox)
                }
                Divider()
            }
        }
    }

    // MARK: - Information

    private var informationSection: some View {
        VStack(alignment: .leading, spacing: 16) {

            if let priority = task.priority {
                detailRow(icon: priority.systemImage, title: "Приоритет", value: priority.title)
            }

            if let date = task.plannedDate {
                detailRow(
                    icon: "calendar",
                    title: "Дата",
                    value: date.formatted(
                        .dateTime
                            .locale(Locale(identifier: "ru_RU"))
                            .day()
                            .month(.wide)
                            .year()
                    )
                )
            }

            if let section = task.plannedSection {
                detailRow(
                    icon: section.systemImage,
                    title: "Время дня",
                    value: section.title
                )
            }

            detailRow(
                icon: project == nil ? "tray" : "folder",
                title: "Проект",
                value: project?.name ?? "Входящие"
            )
        }
    }

    // MARK: - Tags

    @ViewBuilder
    private var tagsSection: some View {
        if !task.tags.isEmpty {
            VStack(alignment: .leading, spacing: 10) {

                Text("Теги")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text(task.tags.map { "#" + $0 }.joined(separator: "  "))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
    }

    // MARK: - Description

    @ViewBuilder
    private var descriptionSection: some View {
        if let description = task.description,
           !description.trimmingCharacters(
                in: .whitespacesAndNewlines
           ).isEmpty {

            VStack(alignment: .leading, spacing: 8) {

                Text("Описание")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text(description)
                    .font(.system(size: 13))
                    .foregroundStyle(.primary)
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
                    .textSelection(.enabled)
            }
        }
    }

    // MARK: - Actions

    private var actionsSection: some View {
        HStack(spacing: 8) {

            Button {
                onToggle()
            } label: {
                Image(
                    systemName: task.isCompleted
                        ? "arrow.uturn.backward"
                        : "checkmark"
                )
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(
                    task.isCompleted ? .secondary : .green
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
                task.isCompleted
                    ? "Вернуть в работу"
                    : "Завершить задачу"
            )

            Spacer()

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.title2)
                    .foregroundStyle(.red)
                    .frame(width: 48, height: 48)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
            .help("Удалить задачу")
            .accessibilityLabel("Удалить задачу")

            Spacer()

            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil")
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

    // MARK: - Detail Row

    private func detailRow(
        icon: String,
        title: String,
        value: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            Label(value, systemImage: icon)
                .font(.system(size: 14, weight: .medium))
        }
    }
}
