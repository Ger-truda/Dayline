import Foundation
import SwiftData

@Model
final class ProjectRecord {

    @Attribute(.unique)
    var id: UUID

    var name: String
    var projectDescription: String?
    var color: String?
    var icon: String?

    init(
        id: UUID = UUID(),
        name: String,
        projectDescription: String? = nil,
        color: String? = nil,
        icon: String? = nil
    ) {
        self.id = id
        self.name = name
        self.projectDescription = projectDescription
        self.color = color
        self.icon = icon
    }
}

extension ProjectRecord {

    convenience init(project: Project) {
        self.init(
            id: project.id,
            name: project.name,
            projectDescription: project.description,
            color: project.color,
            icon: project.icon
        )
    }

    func toDomain() -> Project {
        Project(
            id: id,
            name: name,
            description: projectDescription,
            color: color,
            icon: icon
        )
    }
}
