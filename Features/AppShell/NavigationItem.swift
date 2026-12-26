import Foundation

enum NavigationItem: String, CaseIterable, Identifiable {
    case today = "Сегодня"
    case calendar = "Календарь"
    case inbox = "Входящие"
    case projects = "Проекты"
    case debt = "Долг"
    case trash = "Корзина"

    var id: String {
        rawValue
    }

    var title: String {
        rawValue
    }

    var systemImage: String {
        switch self {
        case .today:
            return "sun.max"
        case .calendar:
            return "calendar"
        case .inbox:
            return "tray"
        case .projects:
            return "folder"
        case .debt:
            return "clock.arrow.circlepath"
        case .trash:
            return "trash"
        }
    }
}
