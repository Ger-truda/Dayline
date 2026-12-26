import SwiftUI

struct SectionSegment: View {

    @Environment(\.daylineAccent) private var accent
    let title: String
    let iconName: String
    let selectedIconName: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {

        Button {
            withAnimation(.snappy(duration: 0.2)) {
                action()
            }
        } label: {

            Image(
                systemName: isSelected
                    ? selectedIconName
                    : iconName
            )
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(
                isSelected
                    ? accent
                    : Color.secondary
            )
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background {
                RoundedRectangle(cornerRadius: 11)
                    .fill(
                        isSelected
                            ? accent.opacity(0.13)
                            : Color.clear
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(PressStyle())
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
