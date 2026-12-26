
import SwiftUI
import SwiftData

struct AppShellView: View {

    @Environment(\.colorScheme) private var colorScheme

    @State private var selection: NavigationItem = .today

    @StateObject private var taskViewModel: TaskViewModel
    @StateObject private var projectsViewModel: ProjectsViewModel

    @State private var newTaskProjectID: UUID?
    @State private var newTaskDate: Date?
    @State private var newTaskSection: PlanningSection?
    @State private var newDraftID = UUID()
    @State private var calendarDate = Calendar.current.startOfDay(for: .now)

    @State private var showTaskEditForm: Bool = false
    private var selectedTaskForContext: Task? { taskViewModel.selectedTask }

    init(context: ModelContext) {

        let repository = SwiftDataDaylineRepository(context: context)

        _taskViewModel = StateObject(
            wrappedValue: TaskViewModel(repository: repository)
        )

        _projectsViewModel = StateObject(
            wrappedValue: ProjectsViewModel(repository: repository)
        )
    }

    // MARK: - Background

    private var daylineBackground: some View {

        ZStack {

            if colorScheme == .dark {

                LinearGradient(
                    colors: [
                        Color(red: 0.12, green: 0.19, blue: 0.34),
                        Color(red: 0.15, green: 0.15, blue: 0.23),
                        Color(red: 0.25, green: 0.15, blue: 0.11)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [
                        Color(red: 0.18, green: 0.34, blue: 0.58).opacity(0.65),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 700
                )

                RadialGradient(
                    colors: [
                        Color(red: 0.55, green: 0.25, blue: 0.13).opacity(0.45),
                        .clear
                    ],
                    center: .bottomTrailing,
                    startRadius: 20,
                    endRadius: 650
                )

            } else {

                LinearGradient(
                    colors: [
                        Color(red: 0.95, green: 1.0, blue: 1.0),
                        Color(red: 0.85, green: 0.95, blue: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [
                        Color.white.opacity(0.7),
                        Color.clear
                    ],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 900
                )

                RadialGradient(
                    colors: [
                        Color(red: 0.8, green: 0.9, blue: 1.0).opacity(0.2),
                        Color.clear
                    ],
                    center: .bottomTrailing,
                    startRadius: 30,
                    endRadius: 700
                )
            }
        }
        .blur(radius: 35)
    }

    // MARK: - Body

    var body: some View {

        HStack(spacing: 0) {

            // Левая колонка — навигация

            SidebarView(
                selection: $selection
            )
            .frame(width: 320)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16))

            Spacer(minLength: 16)

            // Центральная колонка — основное содержимое

            Group {

                if let selectedProject = projectsViewModel.selectedProject {

                    ProjectDetailView(
                        project: selectedProject,
                        onNewTask: {
                            handleTaskSelection(nil)
                            newTaskProjectID = selectedProject.id
                        },
                        onTaskSelected: handleTaskSelection,
                        onTaskEdit: handleTaskEdit,
                        selectedTask: selectedTaskForContext
                    )

                } else {

                    switch selection {

                    case .today, .calendar:

                        TodayView(
                            viewModel: taskViewModel,
                            selection: $selection,
                            calendarDate: $calendarDate,
                            onNewTask: { date, section in
                                handleTaskSelection(nil)
                                newTaskDate = date
                                newTaskSection = section
                            },
                            onTaskSelected: handleTaskSelection,
                            onTaskEdit: handleTaskEdit,
                            selectedTask: selectedTaskForContext
                        )

                    case .inbox:

                        InboxView(onTaskSelected: handleTaskSelection,
                                  onTaskEdit: handleTaskEdit,
                                  selectedTask: selectedTaskForContext)

                    case .projects:

                        ProjectsView()

                    case .debt:

                        DebtView(onTaskSelected: handleTaskSelection,
                                 onTaskEdit: handleTaskEdit,
                                 selectedTask: selectedTaskForContext)

                    case .trash:

                        Text("Корзина")
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Spacer(minLength: 16)

            // Правая колонка — контекстная панель

            contextPanel
                .frame(width: 320)
        }
        .onChange(of: taskViewModel.selectedTaskID) { old, new in
            if old != nil && new == nil && taskViewModel.tasks.allSatisfy({ $0.id != old }) {
                showTaskEditForm = false
            }
        }
        .confirmationDialog(
            taskViewModel.pendingDeletion.count == 1 ? "Удалить задачу?" : "Удалить выбранные задачи?",
            isPresented: Binding(
                get: { !taskViewModel.pendingDeletion.isEmpty },
                set: { if !$0 { taskViewModel.pendingDeletion = [] } }
            ),
            titleVisibility: .visible,
            presenting: taskViewModel.pendingDeletion
        ) { pending in
            Button("Удалить", role: .destructive) {
                taskViewModel.confirmDeletion(pending)
            }
            Button("Отмена", role: .cancel) {}
        } message: { pending in
            if pending.count == 1, let task = pending.first {
                Text("«\(task.title.prefix(100))» и её подзадачи будут удалены безвозвратно.")
            } else {
                Text("Количество задач: \(pending.count). Все их подзадачи также будут удалены.")
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let error = taskViewModel.errorMessage ?? projectsViewModel.errorMessage {
                HStack {
                    Text(error).foregroundStyle(.red)
                    Button("Обновить данные") {
                        taskViewModel.loadTasks()
                        projectsViewModel.loadProjects()
                    }
                }
            }
        }
        .modifier(ProjectDialogs(projects: projectsViewModel, tasks: taskViewModel, selection: $selection))
        .environmentObject(taskViewModel)
        .environmentObject(projectsViewModel)
        .task {

            taskViewModel.loadTasks()
            projectsViewModel.loadProjects()
        }
        .frame(minWidth: 1000, minHeight: 600)
        .background {

            daylineBackground
                .ignoresSafeArea()
        }
        .padding(16)
    }

    // MARK: - Task Selection

    private func handleTaskSelection(_ task: Task?) {

        newTaskProjectID = nil
        newTaskDate = nil
        newTaskSection = nil
        if task == nil { newDraftID = UUID() }
        taskViewModel.selectedTaskID = task?.id
        showTaskEditForm = task == nil
    }

    private func handleTaskEdit(_ task: Task) {
        taskViewModel.selectedTaskID = task.id
        showTaskEditForm = true
    }

    // MARK: - Context Panel

    private var contextPanel: some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("Контекст")
                .font(.title2.bold())

            if showTaskEditForm {

                TaskEditorView(
                    existingTask: selectedTaskForContext,
                    defaultProjectID: newTaskProjectID,
                    defaultDate: newTaskDate,
                    defaultSection: newTaskSection
                ) { updatedTask in

                    guard taskViewModel.saveTask(updatedTask) else { return }
                    taskViewModel.selectedTaskID = updatedTask.id
                    showTaskEditForm = false
                } onClose: {
                    showTaskEditForm = false
                }
                .id(taskViewModel.selectedTaskID ?? newDraftID)

            } else if let selectedTask = selectedTaskForContext {

                TaskDetailView(
                    task: selectedTask,
                    projects: projectsViewModel.projects,
                    onEdit: { handleTaskEdit(selectedTask) },
                    onToggle: { taskViewModel.toggleTask(selectedTask) },
                    onToggleSubtask: { id in
                        taskViewModel.toggleSubtask(id: id, in: selectedTask.id)
                    },
                    onDelete: { taskViewModel.pendingDeletion = [selectedTask] }
                )

            } else {

                Spacer()

                ContentUnavailableView(
                    "Нет выбранной задачи",
                    systemImage: "sidebar.right",
                    description: Text(
                        "Выбери задачу, чтобы посмотреть подробности"
                    )
                )

                Spacer()
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassEffect(
            .regular,
            in: RoundedRectangle(cornerRadius: 16)
        )
    }
}
