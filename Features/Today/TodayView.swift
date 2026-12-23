import SwiftUI

struct TodayView: View {
    
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @EnvironmentObject private var viewModel: TaskViewModel
    @State private var isShowingTaskEditor = false
    @State private var taskToEdit: Task?
    @State private var selectedDate = Calendar.current.startOfDay(for: .now)


    private var todayTasks: [Task] {
        viewModel.tasks.filter { task in
            guard let date = task.plannedDate else {
                return false
            }

            return Calendar.current.isDate(date, inSameDayAs: selectedDate)
        }
    }

    private var completedCount: Int {
        todayTasks.filter { $0.isCompleted }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header

                if let errorMessage = viewModel.errorMessage {
                    ContentUnavailableView(
                        "Ошибка загрузки",
                        systemImage: "exclamationmark.triangle",
                        description: Text(errorMessage)
                    )
                } else {
                    // Прогресс дня пока оставляем отключённым.

                    VStack(spacing: 16) {
                        ForEach(PlanningSection.allCases) { section in
                            sectionCard(section)
                        }
                    }

                    unscheduledCard

                    
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(Color.clear)
        .onAppear {
            viewModel.loadTasks()
        }
        .sheet(isPresented: $isShowingTaskEditor) {
            TaskEditorView(projectId: nil) { task in
                viewModel.saveTask(task)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                isShowingTaskEditor = true
            } label: {
                Image(
                    systemName: "plus"
                )
                .font(.system(size: 24, weight: .semibold))
                .frame(width: 64, height: 64)
                
                .background(.quaternary, in: Circle())
                
            }
            .buttonStyle(.plain)
            .background(Color.accentColor, in: Circle())
            .padding(24)
            }
    }
    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                if Calendar.current.isDateInToday(selectedDate) {
                    Text("Сегодня")
                        .font(.system(size: 34, weight: .bold))
                    Text(
                        selectedDate.formatted(
                            .dateTime
                                .locale(Locale(identifier: "ru_RU"))
                                .weekday(.wide)
                                .day()
                                .month(.wide)
                        )
                    )
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                } else {
                    Text(
                        selectedDate.formatted(
                            .dateTime
                                .locale(Locale(identifier: "ru_RU"))
                                .weekday(.wide)
                                .day()
                                .month(.wide)
                        )
                    )
                    .font(.system(size: 34, weight: .bold))
                }
                
            }
            .contentTransition(.opacity)
            .animation(.easeInOut(duration: 0.3), value: selectedDate)

            Spacer()
            
            HStack(spacing: 12) {
                Button {
                    changeDate(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 36, height: 36)
                            .background(.quaternary, in: Circle())
                    }
                .buttonStyle(.plain)
                .glassEffect(.regular, in: Circle())

                Button {
                    changeDate(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 36, height: 36)
                            .background(.quaternary, in: Circle())
                    }
                .buttonStyle(.plain)
                .glassEffect(.regular, in: Circle())
            }
            .frame(height: 80, alignment: .center)
        }
        .frame(height: 80, alignment: .top)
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

        return VStack(spacing: 0) {
            // Шапка секции
            HStack(spacing: 16) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(sectionColor(section))
                    .frame(width: 32, height: 32)
                    .background {
                        Circle()
                            .fill(sectionColor(section).opacity(0.1))
                    }

                Text(section.title)
                    .font(.system(size: 20, weight: .semibold))

                Spacer()

//                Circle()
//                    .trim(from: 0, to: sectionTasks.count)
//                    .stroke(
//                        sectionColor(section),
//                        style: StrokeStyle(
//                            lineWidth: 2,
//                            lineCap: .round
//                        )
//                    )
//                    .rotationEffect(.degrees(-90))
                
                Text("\(sectionTasks.count)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background {
                        Capsule()
                            .fill(.white.opacity(0.13))
                    }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(sectionColor(section).opacity(0.1))

            // Содержимое секции
            if sectionTasks.isEmpty {
                emptySection
                    .frame(maxWidth: .infinity)
                    .padding(20)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sectionTasks.enumerated()), id: \.element.id) { index, task in
                        TaskRow(
                            task: task,
                            projects: projectsViewModel.projects,
                            onToggle: {
                                viewModel.toggleTask(task)
                            },
                            onEdit: {
                                taskToEdit = task
                            },
                            onDelete: {
                                viewModel.deleteTask(task)
                            }
                        )
                        .sheet(item: $taskToEdit) { task in
                            TaskEditorView(
                                projectId: task.projectId,
                                existingTask: task
                            ) { updatedTask in
                                viewModel.saveTask(updatedTask)
                            }
                        }

                        if index < sectionTasks.count - 1 {
                            Divider()
                                .padding(.leading, 58)
                        }
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(.white.opacity(0.08), lineWidth: 1)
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
                    TaskRow(
                        task: task,
                        projects: projectsViewModel.projects,
                        onToggle: {
                            viewModel.toggleTask(task)
                        },
                        onEdit: {
                            taskToEdit = task
                        },
                        onDelete: {
                            viewModel.deleteTask(task)
                        }
                    )
                    .sheet(item: $taskToEdit) { task in
                        TaskEditorView(
                            projectId: task.projectId,
                            existingTask: task
                        ) { updatedTask in
                            viewModel.saveTask(updatedTask)
                        }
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
            return Color(
                red: 0.72,
                green: 0.63,
                blue: 0.242
            )
        case .afternoon:
            return Color(
                red: 0.78,
                green: 0.48,
                blue: 0.25
            )
        case .evening:
            return Color(
                red: 0.48,
                green: 0.35,
                blue: 0.72
            )
        }
    }

    // MARK: - Data

    
    private func changeDate(by value: Int) {
        selectedDate = Calendar.current.date(
            byAdding: .day,
            value: value,
            to: selectedDate
        ) ?? selectedDate
    }
}
