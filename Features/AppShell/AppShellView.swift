import SwiftUI
import SwiftData

struct AppShellView: View {
    
    @Environment(\.modelContext) private var modelContext

    @State private var selection: NavigationItem = .today

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .frame(minWidth: 190)
        } detail: {
            Group {
                switch selection {
                case .today:
                    TodayView(context: modelContext)

                case .inbox:
                    InboxView(context: modelContext)

                case .debt:
                    DebtView()

                case .projects:
                    ProjectsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 900, minHeight: 600)
    }

    private func placeholder(_ title: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.largeTitle)
                .fontWeight(.semibold)

            Text("Раздел находится в разработке")
                .foregroundStyle(.secondary)
        }
    }
}
