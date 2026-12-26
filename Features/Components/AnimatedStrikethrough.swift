import SwiftUI

struct AnimatedStrikethrough: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let text: String
    let isCompleted: Bool

    @State private var lineProgress: CGFloat = 0

    var body: some View {
        Text(text)
            .lineLimit(1)
            .truncationMode(.tail)
            .foregroundStyle(
                isCompleted ? .secondary : .primary
            )
            .overlay {
                GeometryReader { geometry in
                    Rectangle()
                        .fill(.secondary)
                        .frame(
                            width: geometry.size.width * lineProgress,
                            height: 1.5
                        )
                        .position(
                            x: geometry.size.width * lineProgress / 2,
                            y: geometry.size.height / 2
                        )
                }
                .allowsHitTesting(false)
            }
            .onChange(of: isCompleted) { _, newValue in
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.27)) {
                    lineProgress = newValue ? 1 : 0
                }
            }
            .onAppear {
                lineProgress = isCompleted ? 1 : 0
            }
    }
}
