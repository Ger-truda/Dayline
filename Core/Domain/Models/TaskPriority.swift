import Foundation

enum TaskPriority: String, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .low:
            return "Низкий"
        case .medium:
            return "Средний"
        case .high:
            return "Высокий"
        }
    }

    var systemImage: String {
        switch self {
        case .low:
            return "arrow.down"
        case .medium:
            return "minus"
        case .high:
            return "exclamationmark"
        }
    }
}
