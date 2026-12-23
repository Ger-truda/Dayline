import SwiftUI
import SwiftData

struct AppShellView: View {

    @State private var selection: NavigationItem = .today

    @StateObject private var taskViewModel: TaskViewModel
    @StateObject private var projectsViewModel: ProjectsViewModel
    @State private var selectedProject: Project?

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
    
    private var daylineBackground: some View {
        ZStack {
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
        }
        .blur(radius: 35)
    }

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
                    ProjectDetailView(project: selectedProject)
                } else {
                    switch selection {
                    case .today:
                        TodayView()
                    case .calendar:
                        Text("Календарь")
                    case .inbox:
                        InboxView()
                    case .projects:
                        ProjectsView()
                    case .debt:
                        DebtView()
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

    private var contextPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Контекст")
                .font(.title2.bold())

            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16))
    }
}
