import SwiftUI

struct SidebarView: View {
    @Binding var selection: NavigationItem

    @EnvironmentObject private var projectsViewModel: ProjectsViewModel
    @EnvironmentObject private var taskViewModel: TaskViewModel

    var body: some View {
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

            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(projectsViewModel.projects) { project in
                        projectButton(for: project)
                    }
                }
            }

            Button {
                projectsViewModel.isCreating = true
            } label: {
                Label("Новый проект", systemImage: "plus")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func navigationButton(for item: NavigationItem) -> some View {
        let isSelected = selection == item && projectsViewModel.selectedProjectID == nil

        return Button {
            projectsViewModel.selectedProjectID = nil
            selection = item
        } label: {
            HStack(spacing: 10) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(
                        isSelected
                            ? .white
                            : Color.primary.opacity(0.75)
                    )
                    .frame(width: 22)

                Text(item.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? .white : .primary)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: 9)
                    .fill(
                        isSelected
                            ? Color(red: 0.30, green: 0.48, blue: 0.75).opacity(0.55)
                            : Color.clear
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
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
                                isSelected ? .white : Color.primary.opacity(0.75),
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
                                isSelected ? .white : .secondary
                            )
                    }
                }
                .frame(width: 18, height: 18)

                Text(project.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .lineLimit(1)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: 9)
                    .fill(
                        isSelected
                            ? Color(red: 0.30, green: 0.48, blue: 0.75).opacity(0.55)
                            : Color.clear
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
    }
}
