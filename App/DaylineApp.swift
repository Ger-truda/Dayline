import SwiftUI
import SwiftData

@main
struct DaylineApp: App {
    @State private var database = openDatabase()

    private static func openDatabase() -> Result<ModelContainer, Error> {
        Result {
            try ModelContainer(
                for: TaskRecord.self,
                SubtaskRecord.self,
                ProjectRecord.self
            )
        }
    }

    var body: some Scene {
        WindowGroup {
            switch database {
            case .success(let container):
                AppShellView(context: container.mainContext)
                    .modelContainer(container)
            case .failure(let error):
                ContentUnavailableView {
                    Label("Не удалось открыть базу данных", systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text(error.localizedDescription)
                } actions: {
                    Button("Повторить") { database = Self.openDatabase() }
                }
            }
        }
    }
}
