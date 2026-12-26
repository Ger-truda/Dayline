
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
        VStack(alignment: .leading, spacing: DaylineSpacing.section) {

            ScrollView {
                VStack(alignment: .leading, spacing: DaylineSpacing.section) {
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
        HStack(spacing: DaylineSpacing.inline) {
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
            VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
                HStack(spacing: DaylineSpacing.inline) {
                    Text("Подзадачи").font(.headline)
                    Spacer(minLength: 0)
                    Text("\(task.completedSubtaskCount) из \(task.subtasks.count)")
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.22), value: task.completedSubtaskCount)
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
        VStack(alignment: .leading, spacing: DaylineSpacing.section) {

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
                icon: "tray",
                title: "Проект",
                value: project?.name ?? "Входящие",
                project: project
            )
        }
    }

    // MARK: - Tags

    @ViewBuilder
    private var tagsSection: some View {
        if !task.tags.isEmpty {
            VStack(alignment: .leading, spacing: DaylineSpacing.inline) {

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

            VStack(alignment: .leading, spacing: DaylineSpacing.inline) {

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
        HStack(spacing: DaylineSpacing.inline) {
            DaylineIcon(task.isCompleted ? "Вернуть в работу" : "Завершить задачу",
                        task.isCompleted ? "arrow.uturn.backward" : "checkmark", action: onToggle)
            Spacer(minLength: 0)
            DaylineIcon("Удалить задачу", "trash", role: .destructive, action: onDelete)
            DaylineIcon("Редактировать", "pencil", action: onEdit)
        }
    }

    // MARK: - Detail Row

    private func detailRow(
        icon: String,
        title: String,
        value: String,
        project: Project? = nil
    ) -> some View {

        VStack(alignment: .leading, spacing: DaylineSpacing.inline) {

            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            HStack(spacing: DaylineSpacing.inline) {
                if let project {
                    ProjectBadge(icon: project.icon, color: project.color)
                } else {
                    Image(systemName: icon)
                }
                Text(value)
            }
            .font(.system(size: 14, weight: .medium))
        }
    }
}
