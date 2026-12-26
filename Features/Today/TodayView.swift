import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @ObservedObject var viewModel: TaskViewModel
    @Binding var selection: NavigationItem
    @Binding var calendarDate: Date
    @State private var today = Calendar.current.startOfDay(for: .now)

    let onNewTask: (Date, PlanningSection?) -> Void
    let onTaskSelected: (Task?) -> Void
    let onTaskEdit: (Task) -> Void
    let selectedTask: Task?

    private var day: Date {
        selection == .today ? today : calendarDate
    }

    var body: some View {
        let tasks = PlanningRules.tasks(on: day, from: viewModel.tasks)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if !tasks.isEmpty {
                    progressCard(completed: tasks.filter(\.isCompleted).count, total: tasks.count)
                }
                ForEach(PlanningSection.allCases) { section in
                    sectionCard(section, tasks: tasks.filter { $0.plannedSection == section })
                }
                sectionCard(nil, tasks: tasks.filter { $0.plannedSection == nil })
            }
            .padding(24)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            today = Calendar.current.startOfDay(for: .now)
        }
        .onChange(of: selection) { _, mode in
            if mode == .today { today = Calendar.current.startOfDay(for: .now) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selection == .today ? "Сегодня" : "Календарь")
                    .font(.largeTitle.bold())
                Spacer()
                Button { onNewTask(day, nil) } label: {
                    Label("Новая задача", systemImage: "plus")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderedProminent)
                .help("Добавить задачу на выбранный день")
            }

            HStack(spacing: 8) {
                dayButton(offset: -1)
                DatePicker("День", selection: Binding(
                    get: { day },
                    set: { showDay($0) }
                ), displayedComponents: .date)
                .datePickerStyle(.compact)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "ru_RU"))
                dayButton(offset: 1)
                Spacer()
                if selection == .calendar {
                    Button("Сегодня") { selection = .today }
                        .buttonStyle(.borderless)
                }
            }

            Text(day.formatted(.dateTime.locale(Locale(identifier: "ru_RU"))
                .weekday(.wide).day().month(.wide).year()))
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)
        }
    }

    private func dayButton(offset: Int) -> some View {
        Button {
            if let date = Calendar.current.date(byAdding: .day, value: offset, to: day) {
                showDay(date)
            }
        } label: {
            Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                .frame(width: 30, height: 30)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular, in: Circle())
        .accessibilityLabel(offset < 0 ? "Предыдущий день" : "Следующий день")
    }

    private func showDay(_ date: Date) {
        calendarDate = Calendar.current.startOfDay(for: date)
        selection = Calendar.current.isDateInToday(date) ? .today : .calendar
    }

    private func progressCard(completed: Int, total: Int) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("Прогресс дня").foregroundStyle(.secondary)
                Spacer()
                Text("\(completed) из \(total)").monospacedDigit()
            }
            ProgressView(value: Double(completed), total: Double(total))
                .tint(.green)
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func sectionCard(_ section: PlanningSection?, tasks: [Task]) -> some View {
        let name = section?.title ?? "Без секции"
        return VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: section?.systemImage ?? "circle.dashed")
                    .foregroundStyle(sectionColor(section))
                    .frame(width: 32, height: 32)
                    .background(sectionColor(section).opacity(0.12), in: Circle())
                Text(name).font(.title3.weight(.semibold))
                Text(tasks.count, format: .number).foregroundStyle(.secondary)
                Spacer()
                Button { onNewTask(day, section) } label: {
                    Image(systemName: "plus").frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Добавить задачу: \(name)")
                .help("Добавить задачу: \(name)")
            }
            .padding(12)

            if tasks.isEmpty {
                Text("Здесь пока нет задач")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
            } else {
                ForEach(tasks) { task in
                    Divider().padding(.horizontal, 14)
                    TaskRow(
                        task: task,
                        projects: projectsViewModel.projects,
                        onToggle: { viewModel.toggleTask(task) },
                        onEdit: { onTaskEdit(task) },
                        onDelete: { viewModel.pendingDeletion = [task] },
                        onSelect: { onTaskSelected(task) },
                        isSelected: selectedTask?.id == task.id,
                        isDayPlan: true
                    )
                }
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08))
        }
    }

    private func sectionColor(_ section: PlanningSection?) -> Color {
        switch section {
        case .morning: .yellow
        case .afternoon: .orange
        case .evening: .purple
        case nil: .secondary
        }
    }
}
