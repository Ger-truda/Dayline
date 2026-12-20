import Foundation

enum PlanningSection: String, CaseIterable, Identifiable {
    case morning
    case afternoon
    case evening

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .morning:
            return "Утро"
        case .afternoon:
            return "День"
        case .evening:
            return "Вечер"
        }
    }

    var systemImage: String {
        switch self {
        case .morning:
            return "sunrise"
        case .afternoon:
            return "sun.max"
        case .evening:
            return "moon"
        }
    }
}
