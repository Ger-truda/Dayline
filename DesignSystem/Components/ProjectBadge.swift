import SwiftUI

enum ProjectPalette {
    static let colors: [(key: String?, name: String, hue: Double)] = [
        (nil, "Цвет темы", 0), ("blue", "Синий", 0.60), ("teal", "Бирюзовый", 0.49),
        ("green", "Зелёный", 0.39), ("amber", "Янтарный", 0.10), ("orange", "Персиковый", 0.05),
        ("rose", "Розовый", 0.95), ("purple", "Сиреневый", 0.74)
    ]

    static let icons: [(symbol: String, name: String)] = [
        ("folder", "Папка"), ("briefcase", "Работа"), ("house", "Дом"),
        ("book", "Учёба"), ("heart", "Здоровье"), ("star", "Избранное"),
        ("airplane", "Путешествия"), ("cart", "Покупки"), ("leaf", "Природа"),
        ("dumbbell", "Спорт"), ("music.note", "Музыка"), ("camera", "Фото"),
        ("laptopcomputer", "Компьютер"), ("paintbrush", "Творчество"), ("lightbulb", "Идеи"),
        ("person.2", "Команда"), ("flag", "Цели"), ("gamecontroller", "Игры")
    ]

    static func tint(_ key: String?, scheme: ColorScheme, fallback: Color) -> Color {
        guard let key, let color = colors.first(where: { $0.key == key }) else { return fallback }
        return Color(hue: color.hue, saturation: scheme == .dark ? 0.44 : 0.65,
                     brightness: scheme == .dark ? 0.91 : 0.62)
    }
}

struct ProjectBadge: View {
    @Environment(\.daylineAccent) private var accent
    @Environment(\.colorScheme) private var scheme
    let icon: String?
    let color: String?
    var progress: Double? = nil
    var size: CGFloat = 18

    var body: some View {
        let tint = ProjectPalette.tint(color, scheme: scheme, fallback: accent)
        let symbolSize = size * (progress == nil ? 0.8 : 0.5)
        ZStack {
            if let progress {
                Circle().strokeBorder(tint.opacity(0.2), lineWidth: 2)
                Circle().inset(by: 1)
                    .trim(from: 0, to: progress)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.smooth(duration: 0.28), value: progress)
            }
            Image(systemName: icon ?? "folder")
                .resizable()
                .scaledToFit()
                .frame(width: symbolSize, height: symbolSize)
                .foregroundStyle(tint)
                .contentTransition(.symbolEffect(.replace))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct ProjectProgressBar: View {
    let progress: Double
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(tint.opacity(0.15))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * progress)
                }
        }
        .frame(height: 6)
        .animation(.smooth(duration: 0.3), value: progress)
        .accessibilityHidden(true)
    }
}
