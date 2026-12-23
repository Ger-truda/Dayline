import SwiftUI
import SwiftData

@main
struct DaylineApp: App {

    private let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainer(
                for: TaskRecord.self,
                SubtaskRecord.self,
                ProjectRecord.self
            )
        } catch {
            fatalError("Не удалось создать базу данных: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            AppShellView(context: modelContainer.mainContext)
        }
        .modelContainer(modelContainer)
    }
}
