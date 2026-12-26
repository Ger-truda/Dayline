
import SwiftUI
import SwiftData

struct AppShellView: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("sidebar.pinned") private var pinned = true
    @State private var drawer = false
    @State private var contextHidden = false
    @State private var settings = false

    private var hasContext: Bool { showTaskEditForm || selectedTaskForContext != nil }
    private var showsContext: Bool { hasContext && !contextHidden }
    private var motion: Animation? { reduceMotion ? nil : .snappy(duration: 0.28) }

    @State private var selection: NavigationItem = .today

    @StateObject private var taskViewModel: TaskViewModel
    @StateObject private var projectsViewModel: ProjectsViewModel

    @State private var selectedDay: Date?
    @State private var newTaskProjectID: UUID?
    @State private var newTaskDate: Date?
    @State private var newTaskSection: PlanningSection?
    @State private var newDraftID = UUID()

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

    var body: some View {
        GeometryReader { geometry in
            let layout = PanelLayout(width: geometry.size.width, hasContext: showsContext)
            workspace(layout)
                .onChange(of: layout.sidebarFits) { _, _ in drawer = false }
        }
        .frame(minWidth: 350, idealWidth: 1160, minHeight: 480, idealHeight: 760)
        .onChange(of: selection) { _, destination in
            if destination != .today { selectedDay = nil }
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
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let error = taskViewModel.errorMessage ?? projectsViewModel.errorMessage {
                HStack(spacing: DaylineSpacing.inline) {
                    Text(error).foregroundStyle(.red)
                    Button("Обновить данные") {
                        taskViewModel.loadTasks()
                        projectsViewModel.loadProjects()
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .modifier(ProjectDialogs(projects: projectsViewModel, tasks: taskViewModel, selection: $selection))
        .modifier(WorkspaceTheme(settings: $settings))
        .environmentObject(taskViewModel)
        .environmentObject(projectsViewModel)
        .task {

            taskViewModel.loadTasks()
            projectsViewModel.loadProjects()
        }
    }

    private func workspace(_ layout: PanelLayout) -> some View {
        let sidebarVisible = layout.sidebarFits ? pinned : drawer
        let separateContext = showsContext && layout.contextFits
        let modalContext = showsContext && !layout.contextFits
        return ZStack {
            VStack(spacing: 0) {
                HStack(spacing: DaylineSpacing.inline) {
                    if !sidebarVisible {
                        DaylineIcon("Показать меню", "sidebar.left") {
                            if layout.sidebarFits { pinned = true } else { drawer = true }
                        }
                    }
                    Spacer(minLength: 0)
                    DaylineIcon("Оформление", "paintpalette") { settings = true }
                    if hasContext && !showsContext {
                        DaylineIcon("Открыть контекст", "sidebar.right") { contextHidden = false }
                    }
                }
                .padding(.horizontal, DaylineSpacing.page)
                .padding(.top, DaylineSpacing.section)
                mainContent
                    .padding(.bottom, separateContext ? 0 : DaylineSpacing.actions)
            }
            .padding(.leading, layout.sidebarFits && pinned ? layout.sidebarFootprint : 0)
            .padding(.trailing, separateContext ? layout.contextWidth : 0)
            .allowsHitTesting(!modalContext && !drawer)
            .accessibilityHidden(modalContext || drawer)

            if modalContext {
                scrim { contextHidden = true }
            }

            if hasContext {
                contextPanel
                    .padding(.bottom, DaylineSpacing.actions)
                    .frame(width: layout.contextWidth - 2 * DaylineSpacing.inline)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
                    .padding(DaylineSpacing.inline)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .offset(x: showsContext ? 0 : layout.contextWidth + DaylineSpacing.inline)
                    .opacity(showsContext ? 1 : 0)
                    .disabled(!showsContext || drawer)
                    .allowsHitTesting(showsContext && !drawer)
                    .accessibilityHidden(!showsContext || drawer)
                    .transition(.offset(x: layout.contextWidth).combined(with: .opacity))
            }

            if drawer && !layout.sidebarFits {
                scrim { drawer = false }
            }
            if sidebarVisible {
                VStack(spacing: 0) {
                    HStack(spacing: DaylineSpacing.inline) {
                        Text("Dayline").font(.title2.bold())
                        Spacer(minLength: 0)
                        DaylineIcon("Скрыть меню", "sidebar.left") {
                            if layout.sidebarFits { pinned = false } else { drawer = false }
                        }
                    }
                    .padding(.horizontal, DaylineSpacing.section)
                    .padding(.top, DaylineSpacing.section)
                    SidebarView(selection: $selection) { drawer = false }
                }
                .frame(width: layout.sidebarWidth)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
                .padding(DaylineSpacing.inline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.offset(x: -layout.sidebarWidth).combined(with: .opacity))
            }
        }
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: DaylineSpacing.inline) {
                creationButton("Новая задача", icon: "plus", compact: layout.compact) {
                    drawer = false
                    if showTaskEditForm && selectedTaskForContext == nil {
                        contextHidden = false
                        return
                    }
                    handleTaskSelection(nil)
                    if let project = projectsViewModel.selectedProject {
                        newTaskProjectID = project.id
                    } else if selection == .today {
                        newTaskDate = selectedDay ?? Calendar.current.startOfDay(for: .now)
                    }
                }
                if selection == .projects && projectsViewModel.selectedProject == nil {
                    creationButton("Новый проект", icon: "folder.badge.plus", compact: layout.compact) {
                        drawer = false
                        projectsViewModel.isCreating = true
                    }
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .padding(DaylineSpacing.section)
            .animation(motion, value: projectsViewModel.selectedProjectID)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .animation(motion, value: sidebarVisible)
        .animation(motion, value: showsContext)
        .animation(motion, value: layout.contextFits)
        .animation(motion, value: selection)
    }

    private func creationButton(_ title: String, icon: String, compact: Bool,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: DaylineSpacing.inline) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                if !compact { Text(title).font(.headline) }
            }
            .padding(.horizontal, DaylineSpacing.section)
            .frame(height: 48)
            .contentShape(Capsule())
            .glassEffect(.regular.tint(.primary.opacity(0.055)).interactive(), in: Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(title)
        .help(title)
    }

    private func scrim(_ dismiss: @escaping () -> Void) -> some View {
        Color.black.opacity(0.16)
            .onTapGesture(perform: dismiss)
            .transition(.opacity)
    }

    private var mainContent: some View {
        Group {

            if let selectedProject = projectsViewModel.selectedProject {

                ProjectDetailView(
                    project: selectedProject,
                    onTaskSelected: handleTaskSelection,
                    onTaskEdit: handleTaskEdit,
                    selectedTask: selectedTaskForContext
                )

            } else {

                switch selection {

                case .calendar:
                    EmptyView()

                case .today:

                    TodayView(
                        viewModel: taskViewModel,
                        selectedDay: $selectedDay,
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

    }

    // MARK: - Task Selection

    private func handleTaskSelection(_ task: Task?) {

        if contextHidden && showTaskEditForm && task?.id == taskViewModel.selectedTaskID {
            contextHidden = false
            return
        }
        contextHidden = false
        newTaskProjectID = nil
        newTaskDate = nil
        newTaskSection = nil
        if task == nil { newDraftID = UUID() }
        taskViewModel.selectedTaskID = task?.id
        showTaskEditForm = task == nil
    }

    private func handleTaskEdit(_ task: Task) {
        contextHidden = false
        taskViewModel.selectedTaskID = task.id
        showTaskEditForm = true
    }

    // MARK: - Context Panel

    private var contextPanel: some View {

        VStack(alignment: .leading, spacing: DaylineSpacing.section) {

            HStack(spacing: DaylineSpacing.inline) {
                Text(showTaskEditForm ? "Редактор" : "Детали задачи")
                    .font(.headline)
                Spacer(minLength: 0)
                DaylineIcon("Скрыть контекст", "sidebar.right") { contextHidden = true }
            }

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

            }
        }
        .padding(DaylineSpacing.section)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
