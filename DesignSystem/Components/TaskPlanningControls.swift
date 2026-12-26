import SwiftUI

struct MonthGrid {
    let calendar: Calendar
    let start: Date
    let days: [Date]

    init(containing date: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        let start = calendar.dateInterval(of: .month, for: date)?.start ?? date
        let leading = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        self.calendar = calendar
        self.start = start
        let dayCount = calendar.range(of: .day, in: .month, for: start)?.count ?? 31
        let weeks = (leading + dayCount + 6) / 7
        days = (0..<(weeks * 7)).compactMap { calendar.date(byAdding: .day, value: $0 - leading, to: start) }
    }

    func shifted(by months: Int) -> Date {
        calendar.date(byAdding: .month, value: months, to: start) ?? start
    }
}

struct TaskDateCalendar: View {
    @Binding var selection: Date
    @Environment(\.daylineAccent) private var accent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var displayedMonth: Date
    @State private var today = Date.now
    @State private var hovered: Date?
    private let locale = Locale(identifier: "ru_RU")
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    init(selection: Binding<Date>) {
        _selection = selection
        _displayedMonth = State(initialValue: selection.wrappedValue)
    }

    var body: some View {
        let grid = MonthGrid(containing: displayedMonth)
        VStack(spacing: DaylineSpacing.inline) {
            HStack(spacing: DaylineSpacing.inline) {
                Text(grid.start.formatted(.dateTime.locale(locale).month(.wide).year())
                    .capitalized(with: locale))
                    .font(.headline)
                    .contentTransition(.opacity)
                Spacer(minLength: 0)
                arrow(-1, grid)
                arrow(1, grid)
            }

            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"], id: \.self) { label in
                    Text(label)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.bottom, DaylineSpacing.inline)
                        .accessibilityHidden(true)
                }
                ForEach(grid.days, id: \.self) { date in
                    cell(date, calendar: grid.calendar)
                }
            }
            .id(grid.start)
            .transition(.opacity)

            Divider()
            HStack(spacing: DaylineSpacing.inline) {
                Button {
                    displayedMonth = selection
                } label: {
                    Text(selection.formatted(.dateTime.locale(locale).weekday(.abbreviated).day().month(.abbreviated)))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .help("Показать выбранный день")
                Spacer(minLength: 0)
                Button { choose(.now, calendar: grid.calendar) } label: {
                    Text("Сегодня")
                        .foregroundStyle(accent)
                        .padding(.horizontal, DaylineSpacing.inline)
                        .padding(.vertical, DaylineSpacing.inline)
                        .background(accent.opacity(0.10), in: Capsule())
                        .contentShape(Capsule())
                }
            }
            .buttonStyle(PressStyle())
            .font(.subheadline.weight(.medium))
        }
        .padding(DaylineSpacing.inline)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: grid.start)
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: selection)
        .onChange(of: selection) { _, date in displayedMonth = date }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in today = .now }
    }

    private func arrow(_ step: Int, _ grid: MonthGrid) -> some View {
        Button {
            displayedMonth = grid.shifted(by: step)
        } label: {
            Image(systemName: step < 0 ? "chevron.left" : "chevron.right")
                .font(.caption.weight(.semibold))
                .frame(width: 28, height: 28)
                .background(.primary.opacity(0.055), in: Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(step < 0 ? "Предыдущий месяц" : "Следующий месяц")
    }

    private func cell(_ date: Date, calendar: Calendar) -> some View {
        let selected = calendar.isDate(date, inSameDayAs: selection)
        let current = calendar.isDate(date, inSameDayAs: today)
        let inMonth = calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month)
        return Button {
            choose(date, calendar: calendar)
        } label: {
            Text(String(calendar.component(.day, from: date)))
                .font(.system(size: 13, weight: selected || current ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(selected || current ? accent : Color.primary)
                .opacity(inMonth || selected || current ? 1 : 0.36)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background {
                    Circle()
                        .fill(selected ? accent.opacity(0.21) : Color.primary.opacity(hovered == date ? 0.065 : 0))
                        .overlay { Circle().strokeBorder(current ? accent : .clear, lineWidth: 1) }
                        .frame(width: 30, height: 30)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .onHover { inside in
            if inside { hovered = date } else if hovered == date { hovered = nil }
        }
        .accessibilityLabel(date.formatted(.dateTime.locale(locale).weekday(.wide).day().month(.wide).year()))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func choose(_ date: Date, calendar: Calendar) {
        selection = calendar.startOfDay(for: date)
        displayedMonth = selection
    }
}

struct TaskProjectField: View {
    let projects: [Project]
    @Binding var selection: UUID?
    @Environment(\.daylineAccent) private var accent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
        let project = projects.first { $0.id == selection }
        VStack(spacing: 0) {
            Button { expanded.toggle() } label: {
                HStack(spacing: DaylineSpacing.inline) {
                    projectIcon(project)
                    Text(project?.name ?? "Входящие")
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                }
                .font(.body.weight(.medium))
                .padding(.horizontal, DaylineSpacing.inline)
                .frame(maxWidth: .infinity, minHeight: 40)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Проект")
            .accessibilityValue(project?.name ?? "Входящие")
            .help(project?.name ?? "Входящие")

            if expanded {
                Divider().padding(.horizontal, DaylineSpacing.inline)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        option(nil)
                        ForEach(projects) { project in option(project) }
                    }
                    .padding(DaylineSpacing.inline)
                }
                .frame(height: min(200, 2 * DaylineSpacing.inline + CGFloat(projects.count + 1) * 40))
                .transition(.opacity)
            }
        }
        .buttonStyle(PressStyle())
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: expanded)
    }

    @ViewBuilder
    private func projectIcon(_ project: Project?) -> some View {
        if let project {
            ProjectBadge(icon: project.icon, color: project.color)
        } else {
            Image(systemName: "tray").foregroundStyle(accent).frame(width: 18)
        }
    }

    private func option(_ project: Project?) -> some View {
        let selected = selection == project?.id
        return Button {
            selection = project?.id
            expanded = false
        } label: {
            HStack(spacing: DaylineSpacing.inline) {
                projectIcon(project)
                Text(project?.name ?? "Входящие").lineLimit(1)
                Spacer(minLength: 0)
                if selected { Image(systemName: "checkmark").foregroundStyle(accent) }
            }
            .padding(.horizontal, DaylineSpacing.inline)
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(accent.opacity(selected ? 0.1 : 0), in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(project?.name ?? "Входящие")
    }
}
