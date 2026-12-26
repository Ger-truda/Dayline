import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @ObservedObject var viewModel: TaskViewModel
    @State private var selectedDay: Date?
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
    }

    private var header: some View {
        let isToday = Calendar.current.isDate(day, inSameDayAs: today)
        let date = day.formatted(.dateTime.locale(Locale(identifier: "ru_RU"))
            .weekday(.wide).day().month(.wide).year())

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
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
            HStack(spacing: 8) {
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
        VStack(spacing: 8) {
            HStack {
                Text("Прогресс дня").foregroundStyle(.secondary)
                Spacer()
                Text("\(completed) из \(total)").monospacedDigit()
            }
            ProgressView(value: Double(completed), total: Double(total))
                .animation(.smooth(duration: 0.35), value: completed)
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
                Text(tasks.count, format: .number)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.22), value: tasks.count)
                Spacer()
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
        case .morning: .init(hue: 0.105, saturation: 0.48, brightness: 0.76)
        case .afternoon: .init(hue: 0.05, saturation: 0.42, brightness: 0.76)
        case .evening: .init(hue: 0.72, saturation: 0.28, brightness: 0.72)
        case nil: .secondary
        }
    }
}
