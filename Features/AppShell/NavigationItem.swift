import Foundation

enum NavigationItem: String, CaseIterable, Identifiable {
    case today = "Сегодня"
    case inbox = "Входящие"
    case debt = "Долг"
    case projects = "Проекты"

    var id: String {
        rawValue
    }

    var title: String {
        rawValue
    }

    var systemImage: String {
        switch self {
        case .today:
            return "calendar"
        case .inbox:
            return "tray"
        case .debt:
            return "clock.arrow.circlepath"
        case .projects:
            return "folder"
        }
    }
}
