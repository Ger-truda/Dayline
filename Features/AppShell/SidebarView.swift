import SwiftUI

struct SidebarView: View {
    @Binding var selection: NavigationItem
    let onNavigate: () -> Void
    @Environment(\.daylineAccent) private var accent

    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @EnvironmentObject private var taskViewModel: TaskViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DaylineSpacing.section) {
                Text("ПЛАНИРОВАНИЕ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DaylineSpacing.inline)
                    .padding(.top, DaylineSpacing.section)

                VStack(spacing: 0) {
                    ForEach(NavigationItem.allCases) { item in
                        navigationButton(for: item)
                            .disabled(item == .calendar)
                    }
                }

                Divider()

                Text("ПРОЕКТЫ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DaylineSpacing.inline)

                LazyVStack(spacing: 0) {
                    ForEach(projectsViewModel.projects) { project in
                        projectButton(for: project)
                    }
                }

            }
            .padding(.horizontal, DaylineSpacing.inline)
            .padding(.bottom, DaylineSpacing.section)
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
            HStack(spacing: DaylineSpacing.inline) {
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

                Spacer(minLength: 0)
            }
            .padding(.horizontal, DaylineSpacing.inline)
            .padding(.vertical, DaylineSpacing.inline)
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
            HStack(spacing: DaylineSpacing.inline) {
                ProjectBadge(icon: project.icon, color: project.color, progress: progress, size: 26)

                Text(project.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? accent : .primary)
                    .lineLimit(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, DaylineSpacing.inline)
            .padding(.vertical, DaylineSpacing.inline)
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
