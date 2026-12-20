import Foundation
import SwiftData

@Model
final class SubtaskRecord {

    @Attribute(.unique)
    var id: UUID

    var title: String
    var isCompleted: Bool

    init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
    }
}

extension SubtaskRecord {

    convenience init(subtask: Subtask) {
        self.init(
            id: subtask.id,
            title: subtask.title,
            isCompleted: subtask.isCompleted
        )
    }

    func toDomain() -> Subtask {
        Subtask(
            id: id,
            title: title,
            isCompleted: isCompleted
        )
    }
}
