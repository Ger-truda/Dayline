import Foundation

struct Project: Identifiable {
    let id: UUID
    var name: String
    var description: String?
    var color: String?

    init(
        id: UUID = UUID(),
        name: String,
        description: String? = nil,
        color: String? = nil
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.color = color
    }
}
