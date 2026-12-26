import SwiftUI

struct SidebarView: View {
    @Binding var selection: NavigationItem
    let onNavigate: () -> Void
    @Environment(\.daylineAccent) private var accent

    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @EnvironmentObject private var taskViewModel: TaskViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("ПЛАНИРОВАНИЕ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.top, 20)
                    .padding(.bottom, 4)

                VStack(spacing: 4) {
                    ForEach(NavigationItem.allCases) { item in
                        navigationButton(for: item)
                    }
                }

                Divider()
                    .padding(.vertical, 4)

                Text("ПРОЕКТЫ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)

                LazyVStack(spacing: 4) {
                    ForEach(projectsViewModel.projects) { project in
                        projectButton(for: project)
                    }
                }

            }
            .padding(.horizontal, 10)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func navigationButton(for item: NavigationItem) -> some View {
        let isSelected = selection == item && projectsViewModel.selectedProjectID == nil

        return Button {
            projectsViewModel.selectedProjectID = nil
            selection = item
            onNavigate()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(
                        isSelected
                            ? accent
                            : Color.primary.opacity(0.75)
                    )
                    .frame(width: 22)

                Text(item.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? accent : .primary)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: 9)
                    .fill(
                        isSelected
                            ? accent.opacity(0.17)
                            : Color.clear
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(PressStyle())
        .animation(.snappy(duration: 0.2), value: isSelected)
    }

    private func projectButton(for project: Project) -> some View {
        let isSelected = projectsViewModel.selectedProjectID == project.id

        let progress = PlanningRules.projectProgress(
            projectId: project.id,
            tasks: taskViewModel.tasks
        )

        return Button {
            selection = .projects
            projectsViewModel.selectedProjectID = project.id
            onNavigate()
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(
                            Color.secondary.opacity(0.2),
                            lineWidth: 2
                        )

                    if let progress {
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(
                                isSelected ? accent : Color.primary.opacity(0.75),
                                style: StrokeStyle(
                                    lineWidth: 2,
                                    lineCap: .round
                                )
                            )
                            .rotationEffect(.degrees(-90))
                            .contentTransition(.interpolate)
                            .animation(.easeInOut(duration: 0.25), value: progress)
                    } else {
                        Image(systemName: "folder")
                            .font(.system(size: 11))
                            .foregroundStyle(
                                isSelected ? accent : .secondary
                            )
                    }
                }
                .frame(width: 18, height: 18)

                Text(project.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? accent : .primary)
                    .lineLimit(1)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: 9)
                    .fill(
                        isSelected
                            ? accent.opacity(0.17)
                            : Color.clear
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(PressStyle())
        .animation(.snappy(duration: 0.2), value: isSelected)
    }
}
