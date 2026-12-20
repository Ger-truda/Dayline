import SwiftUI

struct SidebarView: View {

    @Binding var selection: NavigationItem

    var body: some View {
        List(selection: $selection) {
            Section("Планирование") {
                ForEach(NavigationItem.allCases) { item in
                    Label(
                        item.title,
                        systemImage: item.systemImage
                    )
                    .tag(item)
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Dayline")
    }
}
