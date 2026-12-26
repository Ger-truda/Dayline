import SwiftUI

struct SectionSegment: View {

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
                    ? Color.accentColor
                    : Color.secondary
            )
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background {
                RoundedRectangle(cornerRadius: 11)
                    .fill(
                        isSelected
                            ? Color.accentColor.opacity(0.13)
                            : Color.clear
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
