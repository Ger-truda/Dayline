
import SwiftUI
import SwiftData

struct AppShellView: View {

    @Environment(\.colorScheme) private var colorScheme

    @State private var selection: NavigationItem = .today

    @StateObject private var taskViewModel: TaskViewModel
    @StateObject private var projectsViewModel: ProjectsViewModel

    @State private var selectedProject: Project?

    @State private var currentTaskToEdit: Task?
    @State private var showTaskEditForm: Bool = false
    @State private var selectedTaskForContext: Task?

    private let modelContext: ModelContext

    init(context: ModelContext) {

        self.modelContext = context

        _taskViewModel = StateObject(
            wrappedValue: TaskViewModel(context: context)
        )

        _projectsViewModel = StateObject(
            wrappedValue: ProjectsViewModel(context: context)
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
                selection: $selection,
                selectedProject: $selectedProject
            )
            .frame(width: 320)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16))

            Spacer(minLength: 16)

            // Центральная колонка — основное содержимое

            Group {

                if let selectedProject {

                    ProjectDetailView(
                        project: selectedProject,
                        onTaskSelected: handleTaskSelection
                    )

                } else {

                    switch selection {

                    case .today:

                        TodayView(
                            viewModel: taskViewModel,
                            onTaskSelected: handleTaskSelection,
                            onTaskEdit: handleTaskEdit,
                            selectedTask: selectedTaskForContext
                        )

                    case .calendar:

                        Text("Календарь")

                    case .inbox:

                        InboxView(onTaskSelected: handleTaskSelection,
                                  selectedTask: selectedTaskForContext)

                    case .projects:

                        ProjectsView(onTaskSelected: handleTaskSelection,
                                     selectedTask: selectedTaskForContext)

                    case .debt:

                        DebtView(onTaskSelected: handleTaskSelection,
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

        if let task {

            selectedTaskForContext = task
            showTaskEditForm = false

        } else {

            currentTaskToEdit = nil
            showTaskEditForm = true
        }
    }

    // MARK: - Task Editing

    private func handleTaskEdit(_ task: Task) {

        currentTaskToEdit = task
        showTaskEditForm = true
    }

    // MARK: - Context Panel

    private var contextPanel: some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("Контекст")
                .font(.title2.bold())

            if showTaskEditForm {

                TaskEditorView(
                    projectId: currentTaskToEdit?.projectId,
                    existingTask: currentTaskToEdit
                ) { updatedTask in

                    taskViewModel.saveTask(updatedTask)

                    selectedTaskForContext = updatedTask

                    showTaskEditForm = false
                    currentTaskToEdit = nil

                } onClose: {

                    showTaskEditForm = false
                    currentTaskToEdit = nil
                }

            } else if let selectedTask = selectedTaskForContext {

                TaskDetailView(
                    task: selectedTask,
                    projects: projectsViewModel.projects,
                    onEdit: {

                        currentTaskToEdit = selectedTask
                        showTaskEditForm = true
                    },
                    onToggle: {

                        taskViewModel.toggleTask(selectedTask)

                        // Получаем обновлённую задачу из ViewModel
                        if let updatedTask = taskViewModel.tasks.first(
                            where: { $0.id == selectedTask.id }
                        ) {
                            selectedTaskForContext = updatedTask
                        }
                    }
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
