import SwiftUI
import SwiftData

struct DeveloperTestView: View {

    @Environment(\.modelContext) private var modelContext

    @State private var tasks: [Task] = []
    @State private var status = "База данных готова"

    private var repository: SwiftDataDaylineRepository {
        SwiftDataDaylineRepository(context: modelContext)
    }

    var body: some View {
        VStack(spacing: DaylineSpacing.section) {

            Text("Dayline — Database Test")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text(status)
                .foregroundStyle(.secondary)

            HStack(spacing: DaylineSpacing.inline) {
                Button("Создать задачу") {
                    createTask()
                }

                Button("Обновить список") {
                    loadTasks()
                }
            }

            HStack(spacing: DaylineSpacing.inline) {
                Button("Изменить первую") {
                    updateFirstTask()
                }
                .disabled(tasks.isEmpty)

                Button("Удалить первую") {
                    deleteFirstTask()
                }
                .disabled(tasks.isEmpty)
            }

            Divider()

            List(tasks) { task in
                VStack(alignment: .leading, spacing: DaylineSpacing.inline) {
                    Text(task.title)
                        .font(.headline)

                    Text(task.isCompleted ? "Выполнена" : "Не выполнена")
                        .foregroundStyle(.secondary)

                    Text(task.id.uuidString)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, DaylineSpacing.section)
                .padding(.vertical, DaylineSpacing.inline)
                .listRowInsets(EdgeInsets())
            }
            .daylineList()
        }
        .padding(DaylineSpacing.page)
        .frame(minWidth: 700, minHeight: 500)
        .onAppear {
            loadTasks()
        }
    }

    // MARK: - Create

    private func createTask() {
        let task = Task(
            title: "Тестовая задача \(tasks.count + 1)",
            description: "Проверка SwiftData",
            plannedDate: .now
        )

        do {
            try repository.saveTask(task)
            status = "Задача успешно сохранена"
            loadTasks()
        } catch {
            status = "Ошибка создания: \(error.localizedDescription)"
        }
    }

    // MARK: - Read

    private func loadTasks() {
        do {
            tasks = try repository.fetchTasks()
            status = "Загружено задач: \(tasks.count)"
        } catch {
            status = "Ошибка чтения: \(error.localizedDescription)"
        }
    }

    // MARK: - Update

    private func updateFirstTask() {
        guard var task = tasks.first else {
            return
        }

        task.title += " (изменена)"
        task.isCompleted.toggle()

        do {
            try repository.saveTask(task)
            status = "Задача успешно обновлена"
            loadTasks()
        } catch {
            status = "Ошибка обновления: \(error.localizedDescription)"
        }
    }

    // MARK: - Delete

    private func deleteFirstTask() {
        guard let task = tasks.first else {
            return
        }

        do {
            try repository.deleteTask(id: task.id)
            status = "Задача успешно удалена"
            loadTasks()
        } catch {
            status = "Ошибка удаления: \(error.localizedDescription)"
        }
    }
}
