import SwiftUI

enum DaylineSpacing {
    static let inline: CGFloat = 8
    static let section = inline * 2
    static let page = inline * 3
    static let large = inline * 4
    static let actions = inline * 8
}

extension View {
    func daylineEmptyState() -> some View {
        multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    func daylineList() -> some View {
        listStyle(.plain)
            .contentMargins(.all, 0, for: .scrollContent)
            .scrollContentBackground(.hidden)
    }
}

struct PanelLayout: Equatable {
    let width: CGFloat
    let hasContext: Bool

    var sidebarWidth: CGFloat { min(248, max(0, width - 32)) }
    var sidebarFootprint: CGFloat { sidebarWidth + 2 * DaylineSpacing.inline }
    var contextWidth: CGFloat { compact ? width : 336 }
    var sidebarFits: Bool { width >= (hasContext ? 1040 : 700) }
    var contextFits: Bool { width >= 760 }
    var compact: Bool { width < 540 }
}

enum AppearanceMode: String, CaseIterable {
    case system, light, dark

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var title: String {
        switch self {
        case .system: "Система"
        case .light: "Светлая"
        case .dark: "Тёмная"
        }
    }
}

struct WorkspaceTheme: ViewModifier {
    @Environment(\.colorScheme) private var system
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("appearance.mode") private var mode = AppearanceMode.system
    @AppStorage("light.hue") private var lightHue = 0.57
    @AppStorage("dark.hue") private var darkHue = 0.59
    @AppStorage("light.depth") private var lightDepth = 0.065
    @AppStorage("dark.depth") private var darkDepth = 0.15
    @Binding var settings: Bool

    private var dark: Bool { (mode.scheme ?? system) == .dark }
    private var hue: Double { dark ? darkHue : lightHue }
    private var depth: Double { dark ? darkDepth : lightDepth }
    private var accent: Color {
        Color(hue: hue, saturation: dark ? 0.33 : 0.52, brightness: dark ? 0.88 : 0.54)
    }

    func body(content: Content) -> some View {
        content
            .popover(isPresented: $settings, attachmentAnchor: .point(UnitPoint(x: 0.9, y: 0.08)), arrowEdge: .top) {
                VStack(alignment: .leading, spacing: DaylineSpacing.section) {
                    HStack(spacing: DaylineSpacing.inline) {
                        Text("Оформление").font(.title2.bold())
                        Spacer(minLength: 0)
                        DaylineIcon("Закрыть", "xmark") { settings = false }
                    }
                    Picker("Тема", selection: $mode) {
                        ForEach(AppearanceMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)

                    Text(dark ? "Настройки тёмной темы" : "Настройки светлой темы")
                        .font(.subheadline.weight(.medium))
                    HStack(spacing: DaylineSpacing.inline) {
                        ForEach([0.57, 0.43, 0.73, 0.06, 0.95], id: \.self) { value in
                            Button {
                                if dark { darkHue = value } else { lightHue = value }
                            } label: {
                                Circle()
                                    .fill(Color(hue: value, saturation: 0.4, brightness: 0.68))
                                    .frame(width: 30, height: 30)
                                    .overlay {
                                        if hue == value { Image(systemName: "checkmark").foregroundStyle(.white) }
                                    }
                            }
                            .buttonStyle(PressStyle())
                            .accessibilityLabel("Цвет \(Int(value * 360))°")
                        }
                    }
                    Text("Оттенок акцента")
                    Slider(value: dark ? $darkHue : $lightHue, in: 0...1)
                        .accessibilityLabel("Оттенок акцента")
                    Text("Насыщенность фона")
                    Slider(value: dark ? $darkDepth : $lightDepth, in: 0...0.28)
                        .accessibilityLabel("Насыщенность фона")
                    Button("Сбросить настройки этой темы") {
                        if dark { darkHue = 0.59; darkDepth = 0.15 }
                        else { lightHue = 0.57; lightDepth = 0.065 }
                    }
                    .buttonStyle(.glass)
                }
                .frame(width: 250)
                .padding(DaylineSpacing.section)
                .preferredColorScheme(mode.scheme)
            }
            .background {
                LinearGradient(colors: [
                    Color(hue: hue, saturation: depth, brightness: dark ? 0.23 : 0.97),
                    Color(white: dark ? 0.125 : 0.955),
                    Color(hue: hue + 0.07 > 1 ? hue - 0.93 : hue + 0.07,
                          saturation: depth * 0.7, brightness: dark ? 0.18 : 0.92)
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            }
            .tint(accent)
            .environment(\.daylineAccent, accent)
            .preferredColorScheme(mode.scheme)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: dark)
            .transaction { if reduceMotion { $0.disablesAnimations = true } }
    }
}

extension EnvironmentValues {
    @Entry var daylineAccent: Color = .accentColor
}

struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.16), value: configuration.isPressed)
    }
}

struct DaylineIcon: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false
    let title: String
    let symbol: String
    let action: () -> Void
    let role: ButtonRole?

    init(_ title: String, _ symbol: String, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.role = role
        self.action = action
    }

    var body: some View {
        Button(role: role, action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 40, height: 40)
                .contentShape(Circle())
                .glassEffect(.regular.interactive(), in: Circle())
        }
        .buttonStyle(PressStyle())
        .scaleEffect(hovering && !reduceMotion ? 1.055 : 1)
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: hovering)
        .accessibilityLabel(title)
        .help(title)
    }
}
