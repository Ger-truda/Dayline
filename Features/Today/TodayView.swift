import SwiftUI
import UniformTypeIdentifiers

private nonisolated struct DayTaskDrag: Codable, Transferable {
    let id: UUID

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: UTType(exportedAs: "ger.truda.dayline.task-reference"))
            .visibility(.ownProcess)
    }
}

private struct TaskDragSource: ViewModifier {
    let task: Task
    @State private var size = CGSize.zero
    @State private var grabPoint: CGPoint?

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .onContinuousHover(coordinateSpace: .local) { phase in
                if case .active(let point) = phase { grabPoint = point }
            }
            .draggable(DayTaskDrag(id: task.id)) {
                // Match the source bounds so the drag image shares the row's hotspot.
                let width = min(size.width, 220)
                let point = grabPoint ?? CGPoint(x: size.width / 2, y: size.height / 2)
                let anchor = CGPoint(x: min(max(point.x, width / 2), size.width - width / 2),
                                     y: min(max(point.y, 20), size.height - 20))
                Label(task.title, systemImage: task.isCompleted ? "checkmark.circle" : "circle")
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .padding(.horizontal, DaylineSpacing.section)
                    .frame(width: width, height: 40)
                    .background(.regularMaterial, in: Capsule())
                    .position(anchor)
                    .frame(width: size.width, height: size.height)
            }
            .dragPreviewsFormation(.none)
            .dragConfiguration(DragConfiguration(
                operationsWithinApp: .init(allowMove: true),
                operationsOutsideApp: .init(allowCopy: false)
            ))
    }
}

private struct SectionDropTarget: ViewModifier {
    @Environment(\.daylineAccent) private var accent
    @State private var targeted = false
    let place: (UUID) -> Void

    func body(content: Content) -> some View {
        content
            .contentShape(RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .fill(accent.opacity(targeted ? 0.09 : 0))
                    .strokeBorder(targeted ? accent : .primary.opacity(0.08), lineWidth: targeted ? 2 : 1)
                    .allowsHitTesting(false)
            }
            .animation(.snappy(duration: 0.18), value: targeted)
            .dropDestination(for: DayTaskDrag.self) { items, _ in
                guard let item = items.first else { return }
                place(item.id)
            }
            .dropConfiguration { _ in DropConfiguration(operation: .move) }
            .onDropSessionUpdated { session in
                targeted = session.phase == .entering || session.phase == .active
            }
    }
}

struct TodayView: View {
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @ObservedObject var viewModel: TaskViewModel
    @Binding var selectedDay: Date?
    @AppStorage("today.debtCollapsed") private var debtCollapsed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var today = Calendar.current.startOfDay(for: .now)

    let onNewTask: (Date, PlanningSection?) -> Void
    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    private var day: Date {
        selectedDay ?? today
    }

    var body: some View {
        let tasks = PlanningRules.tasks(on: day, from: viewModel.tasks)
        let overdue = Calendar.current.isDate(day, inSameDayAs: today)
            ? PlanningRules.overdueTasks(from: viewModel.tasks, today: today)
            : []
        ScrollView {
            VStack(alignment: .leading, spacing: DaylineSpacing.section) {
                header
                if !tasks.isEmpty {
                    progressCard(completed: tasks.filter(\.isCompleted).count, total: tasks.count)
                }
                if !overdue.isEmpty {
                    debtCard(overdue)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
                ForEach(PlanningSection.allCases) { section in
                    sectionCard(section, tasks: tasks.filter { $0.plannedSection == section })
                }
                sectionCard(nil, tasks: tasks.filter { $0.plannedSection == nil })
            }
            .animation(.snappy(duration: 0.24), value: overdue.map(\.id))
            .padding(DaylineSpacing.page)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            today = Calendar.current.startOfDay(for: .now)
        }
    }

    private var header: some View {
        let isToday = Calendar.current.isDate(day, inSameDayAs: today)
        let date = day.formatted(.dateTime.locale(Locale(identifier: "ru_RU"))
            .weekday(.wide).day().month(.wide).year())

        return HStack(spacing: DaylineSpacing.inline) {
            VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
                if isToday {
                    Text("Сегодня").font(.largeTitle.bold())
                    Text(date).font(.subheadline).foregroundStyle(.secondary)
                } else {
                    Text(date)
                        .font(.largeTitle.bold())
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }
            .contentTransition(.opacity)
            .animation(.easeInOut(duration: 0.2), value: day)

            Spacer(minLength: 0)
            HStack(spacing: DaylineSpacing.inline) {
                dayButton(offset: -1)
                dayButton(offset: 1)
            }
            .fixedSize()
        }
        .frame(minHeight: 68)
    }

    private func dayButton(offset: Int) -> some View {
        DaylineIcon(offset < 0 ? "Предыдущий день" : "Следующий день",
                    offset < 0 ? "chevron.left" : "chevron.right") {
            if let date = Calendar.current.date(byAdding: .day, value: offset, to: day) {
                selectedDay = Calendar.current.isDate(date, inSameDayAs: today) ? nil : date
            }
        }
    }

    private func progressCard(completed: Int, total: Int) -> some View {
        VStack(spacing: DaylineSpacing.inline) {
            HStack(spacing: DaylineSpacing.inline) {
                Text("Прогресс дня").foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text("\(completed) из \(total)").monospacedDigit()
            }
            ProgressView(value: Double(completed), total: Double(total))
                .animation(.smooth(duration: 0.35), value: completed)
        }
        .padding(DaylineSpacing.section)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func sectionCard(_ section: PlanningSection?, tasks: [Task]) -> some View {
        let name = section?.title ?? "Без секции"
        return VStack(spacing: 0) {
            HStack(spacing: DaylineSpacing.inline) {
                Image(systemName: section?.systemImage ?? "circle.dashed")
                    .foregroundStyle(sectionColor(section))
                    .frame(width: 32, height: 32)
                    .background(sectionColor(section).opacity(0.12), in: Circle())
                Text(name).font(.title3.weight(.semibold))
                Text(tasks.count, format: .number)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.22), value: tasks.count)
                Spacer(minLength: 0)
                Button { onNewTask(day, section) } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Добавить задачу: \(name)")
                .help("Добавить задачу: \(name)")
            }
            .padding(DaylineSpacing.section)

            if tasks.isEmpty {
                Text("Здесь пока нет задач")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, DaylineSpacing.section)
                    .padding(.bottom, DaylineSpacing.section)
            } else {
                taskRows(tasks, overdue: false)
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .modifier(SectionDropTarget { id in
            viewModel.placeTask(id: id, on: day, in: section)
        })
    }

    private func debtCard(_ tasks: [Task]) -> some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.24)) {
                    debtCollapsed.toggle()
                }
            } label: {
                HStack(spacing: DaylineSpacing.inline) {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .background(.primary.opacity(0.06), in: Circle())
                    Text("Долг").font(.title3.weight(.semibold))
                    Text(tasks.count, format: .number)
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(debtCollapsed ? -90 : 0))
                        .frame(width: 32, height: 32)
                }
                .padding(DaylineSpacing.section)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityValue(debtCollapsed ? "Свёрнуто" : "Развёрнуто")
            .help(debtCollapsed ? "Развернуть долг" : "Свернуть долг")

            if !debtCollapsed {
                taskRows(tasks, overdue: true)
                    .transition(.opacity)
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08))
                .allowsHitTesting(false)
        }
    }

    private func taskRows(_ tasks: [Task], overdue: Bool) -> some View {
        ForEach(tasks) { task in
            Divider().padding(.horizontal, DaylineSpacing.section)
            TaskRow(
                task: task,
                projects: projectsViewModel.projects,
                onToggle: { viewModel.toggleTask(task) },
                onEdit: { onTaskEdit(task) },
                onDelete: { viewModel.pendingDeletion = [task] },
                onSelect: { onTaskSelected(task) },
                isSelected: selectedTask?.id == task.id,
                showsScheduling: overdue,
                isDayPlan: !overdue
            )
            .modifier(TaskDragSource(task: task))
        }
    }

    private func sectionColor(_ section: PlanningSection?) -> Color {
        switch section {
        case .morning: .init(hue: 0.105, saturation: 0.48, brightness: 0.76)
        case .afternoon: .init(hue: 0.05, saturation: 0.42, brightness: 0.76)
        case .evening: .init(hue: 0.72, saturation: 0.28, brightness: 0.72)
        case nil: .secondary
        }
    }
}
