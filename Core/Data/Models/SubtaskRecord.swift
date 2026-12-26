import Foundation
import SwiftData

@Model
final class SubtaskRecord {

    @Attribute(.unique)
    var id: UUID

    var title: String
    var isCompleted: Bool
    var position: Int?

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

    convenience init(subtask: Subtask, position: Int) {
        self.init(
            id: subtask.id,
            title: subtask.title,
            isCompleted: subtask.isCompleted
        )
        self.position = position
    }

    func toDomain() -> Subtask {
        Subtask(
            id: id,
            title: title,
            isCompleted: isCompleted
        )
    }
}
