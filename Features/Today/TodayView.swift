import SwiftUI
import SwiftData

struct TodayView: View {

    @Environment(\.modelContext) private var modelContext

    @State private var tasks: [Task] = []
    @State private var errorMessage: String?
    @State private var isShowingTaskEditor = false

    private var repository: SwiftDataDaylineRepository {
        SwiftDataDaylineRepository(context: modelContext)
    }

    private var todayTasks: [Task] {
        tasks.filter { task in
            guard let date = task.plannedDate else {
                return false
            }

            return Calendar.current.isDateInToday(date)
        }
    }

    private var completedCount: Int {
        todayTasks.filter { $0.isCompleted }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {

                header

                if let errorMessage {
                    ContentUnavailableView(
                        "Ошибка загрузки",
                        systemImage: "exclamationmark.triangle",
                        description: Text(errorMessage)
                    )
                } else {

                    if !todayTasks.isEmpty {
                        progressCard
                    }

                    ForEach(PlanningSection.allCases) { section in
                        sectionCard(section)
                    }

                    unscheduledCard
                }
            }
            .padding(.horizontal, 42)
            .padding(.vertical, 36)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            loadTasks()
        }
        .sheet(isPresented: $isShowingTaskEditor) {
            TaskEditorView(projectId: nil)  { task in
                do {
                    try repository.saveTask(task)
                    loadTasks()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {

            VStack(alignment: .leading, spacing: 7) {

                Text("Сегодня")
                    .font(.system(size: 34, weight: .bold))

                Text(
                    Date.now.formatted(
                        .dateTime
                            .weekday(.wide)
                            .day()
                            .month(.wide)
                    )
                )
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isShowingTaskEditor = true
            } label: {
                Label("Новая задача", systemImage: "plus")
                    .font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 5)
            }
            .buttonStyle(.glass)
            .controlSize(.large)
        }
    }

    // MARK: - Progress

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 12) {

            HStack {
                Text("Прогресс дня")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                Spacer()

                Text("\(completedCount) из \(todayTasks.count)")
                    .font(.subheadline.weight(.semibold))
            }

            ProgressView(
                value: Double(completedCount),
                total: Double(todayTasks.count)
            )
            .tint(.green)
        }
        .padding(18)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(.regularMaterial)
        }
    }

    // MARK: - Section Card

    private func sectionCard(
        _ section: PlanningSection
    ) -> some View {

        let sectionTasks = todayTasks.filter {
            $0.plannedSection == section
        }

        return VStack(alignment: .leading, spacing: 16) {

            HStack(spacing: 10) {

                Image(systemName: section.systemImage)
                    .font(.system(size: 16))
                    .foregroundStyle(sectionColor(section))

                Text(section.title)
                    .font(.system(size: 18, weight: .semibold))

                Spacer()

                Text("\(sectionTasks.count)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            if sectionTasks.isEmpty {
                emptySection
            } else {
                VStack(spacing: 2) {
                    ForEach(sectionTasks) { task in
                        taskRow(task)
                    }
                }
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 18)
                .fill(.regularMaterial)
        }
    }

    // MARK: - Unscheduled

    private var unscheduledCard: some View {

        let unscheduledTasks = todayTasks.filter {
            $0.plannedSection == nil
        }

        return VStack(alignment: .leading, spacing: 14) {

            HStack {
                Text("Без секции")
                    .font(.system(size: 17, weight: .semibold))

                Spacer()

                Text("\(unscheduledTasks.count)")
                    .foregroundStyle(.secondary)
            }

            if unscheduledTasks.isEmpty {
                emptySection
            } else {
                ForEach(unscheduledTasks) { task in
                    taskRow(task)
                }
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 18)
                .fill(.regularMaterial)
        }
    }

    // MARK: - Task Row

    private func taskRow(_ task: Task) -> some View {
        HStack(spacing: 12) {

            Button {
                toggleTask(task)
            } label: {
                Image(
                    systemName: task.isCompleted
                        ? "checkmark.circle.fill"
                        : "circle"
                )
                .font(.system(size: 19))
                .foregroundStyle(
                    task.isCompleted ? .green : .secondary
                )
            }
            .buttonStyle(.plain)

            Text(task.title)
                .font(.system(size: 14))
                .strikethrough(task.isCompleted)
                .foregroundStyle(
                    task.isCompleted ? .secondary : .primary
                )

            Spacer()

            if let priority = task.priority {
                Image(systemName: priority.systemImage)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
    }

    // MARK: - Empty State

    private var emptySection: some View {
        HStack {
            Text("Здесь пока нет задач")
                .font(.system(size: 13))
                .foregroundStyle(.tertiary)

            Spacer()
        }
        .padding(.vertical, 8)
    }

    // MARK: - Section Colors

    private func sectionColor(
        _ section: PlanningSection
    ) -> Color {
        switch section {
        case .morning:
            return .orange
        case .afternoon:
            return .blue
        case .evening:
            return .purple
        }
    }

    // MARK: - Data

    private func loadTasks() {
        do {
            tasks = try repository.fetchTasks()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func toggleTask(_ originalTask: Task) {
        var task = originalTask

        if task.isCompleted {
            PlanningRules.reopen(&task)
        } else {
            PlanningRules.complete(&task)
        }

        do {
            try repository.saveTask(task)
            loadTasks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
