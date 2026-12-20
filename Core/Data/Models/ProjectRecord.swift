import Foundation
import SwiftData

@Model
final class ProjectRecord {

    @Attribute(.unique)
    var id: UUID

    var name: String
    var projectDescription: String?
    var color: String?

    init(
        id: UUID = UUID(),
        name: String,
        projectDescription: String? = nil,
        color: String? = nil
    ) {
        self.id = id
        self.name = name
        self.projectDescription = projectDescription
        self.color = color
    }
}

extension ProjectRecord {

    convenience init(project: Project) {
        self.init(
            id: project.id,
            name: project.name,
            projectDescription: project.description,
            color: project.color
        )
    }

    func toDomain() -> Project {
        Project(
            id: id,
            name: name,
            description: projectDescription,
            color: color
        )
    }
}
