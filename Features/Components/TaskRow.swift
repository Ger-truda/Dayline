
import SwiftUI

struct TaskRow: View {

    @EnvironmentObject private var taskModel: TaskViewModel
    @EnvironmentObject private var projectModel: ProjectsViewModel

    @Environment(\.daylineAccent) private var themeAccent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let task: Task
    let projects: [Project]?

    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onSelect: () -> Void

    var isSelected: Bool = false
    var removesFromProject = false
    var projectTint: Color? = nil
    var showsScheduling = false
    var isDayPlan = false

    private var accent: Color { projectTint ?? themeAccent }

    var body: some View {

        HStack(spacing: DaylineSpacing.inline) {

            // Чекбокс
            Button {
                onToggle()
            } label: {
                Image(
                    systemName: task.isCompleted
                        ? "checkmark.circle.fill"
                        : "circle"
                )
                .font(.system(size: 19))
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.bounce, options: .nonRepeating, value: reduceMotion ? false : task.isCompleted)
                .frame(width: 32, height: 38)
                .contentShape(Rectangle())
                .foregroundStyle(
                    task.isCompleted ? accent : (projectTint?.opacity(0.75) ?? .secondary)
                )
            }
            .buttonStyle(PressStyle())

            .accessibilityLabel(task.isCompleted ? "Вернуть в работу" : "Завершить задачу")

            // Название и дополнительные данные
            Button {
                onSelect()
            } label: {

                VStack(alignment: .leading, spacing: DaylineSpacing.inline) {

                    AnimatedStrikethrough(
                        text: task.title,
                        isCompleted: task.isCompleted
                    )

                    HStack(spacing: DaylineSpacing.inline) {

                        if showsScheduling, let date = task.plannedDate {
                            Label(date.formatted(.dateTime.day().month(.abbreviated)), systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize()
                        }

                        if !task.subtasks.isEmpty {
                            Label("\(task.completedSubtaskCount)/\(task.subtasks.count)", systemImage: "checklist")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(projectTint ?? .secondary)
                                .fixedSize()
                                .accessibilityLabel("Подзадачи: \(task.completedSubtaskCount) из \(task.subtasks.count)")
                        }

                        if let projectId = task.projectId,
                           let project = projects?.first(
                               where: { $0.id == projectId }
                           ) {

                            HStack(spacing: DaylineSpacing.inline) {
                                ProjectBadge(icon: project.icon, color: project.color, size: 15)
                                Text(project.name)
                            }
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, DaylineSpacing.inline)
                                .frame(height: 24)
                                .background(.white.opacity(0.07))
                                .clipShape(Capsule())
                        }

                        ForEach(Array(task.tags.prefix(2).enumerated()), id: \.offset) { _, tag in

                            Text("#\(tag)")
                                .font(.system(size: 11))
                                .foregroundStyle(accent)
                                .padding(.horizontal, DaylineSpacing.inline)
                                .frame(height: 24)
                                .background(accent.opacity(0.09))
                                .clipShape(Capsule())
                        }
                    }
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())


            // Приоритет
            if let priority = task.priority {

                Image(systemName: priority.systemImage)
                    .font(.system(size: 13))
                    .foregroundStyle(projectTint ?? .orange)
                    .help(priority.title)
            }

            // Меню действий
            Menu {

                Button {
                    onEdit()
                } label: {
                    Label("Редактировать", systemImage: "pencil")
                }

                if showsScheduling || isDayPlan {
                    Menu {
                        Button("Сегодня") { taskModel.scheduleTask(id: task.id, for: .now) }
                        Button("Завтра") {
                            if let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now) {
                                taskModel.scheduleTask(id: task.id, for: tomorrow)
                            }
                        }
                        if isDayPlan, let day = task.plannedDate,
                           let next = Calendar.current.date(byAdding: .day, value: 1, to: day),
                           !Calendar.current.isDateInToday(day),
                           !Calendar.current.isDateInToday(next) {
                            Button("На следующий день") { taskModel.scheduleTask(id: task.id, for: next) }
                        }
                        Button("Выбрать дату…", action: onEdit)
                        if task.plannedDate != nil {
                            Button("Убрать дату") { taskModel.scheduleTask(id: task.id, for: nil) }
                        }
                    } label: {
                        Label("Запланировать", systemImage: "calendar")
                    }
                }

                if isDayPlan {
                    Menu {
                        ForEach(PlanningSection.allCases) { section in
                            Button {
                                taskModel.moveTask(id: task.id, toSection: section)
                            } label: {
                                Label(section.title, systemImage: section.systemImage)
                            }
                            .disabled(task.plannedSection == section)
                        }
                        Button("Без секции") { taskModel.moveTask(id: task.id, toSection: nil) }
                            .disabled(task.plannedSection == nil)
                    } label: {
                        Label("Время дня", systemImage: "clock")
                    }
                }

                let destinations = projectModel.projects.filter { $0.id != task.projectId }
                if !destinations.isEmpty {
                    Menu {
                        ForEach(destinations) { project in
                            Button {
                                taskModel.moveTask(id: task.id, to: project.id)
                            } label: {
                                Label(project.name, systemImage: project.icon ?? "folder")
                            }
                        }
                    } label: {
                        Label("Перенести в проект", systemImage: "folder")
                    }
                }

                Divider()

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label(removesFromProject ? "Убрать из проекта" : "Удалить задачу",
                          systemImage: removesFromProject ? "folder.badge.minus" : "trash")
                }

            } label: {

                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 72, alignment: .center)
        .padding(.horizontal, DaylineSpacing.section)

        // Подсветка выбранной задачи
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    isSelected
                        ? accent.opacity(0.12)
                        : Color.clear
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    isSelected
                        ? accent.opacity(0.3)
                        : Color.clear,
                    lineWidth: 1
                )
        }
        .animation(.snappy(duration: 0.2), value: isSelected)
        .contentShape(Rectangle())
    }
}
