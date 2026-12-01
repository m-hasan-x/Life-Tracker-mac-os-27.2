import SwiftUI

struct GoalsView: View {
    @EnvironmentObject var store: AppStore

    enum Filter: String, CaseIterable, Identifiable {
        case all = "All Goals", daily = "Daily Targets", weekly = "Weekly Milestones"
        case longTerm = "Long-Term Vision", completed = "Completed"
        var id: String { rawValue }
    }

    @State private var filter: Filter = .all
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20, alignment: .top), count: 2)

    private func matches(_ g: Goal, _ f: Filter) -> Bool {
        switch f {
        case .all: true
        case .daily: g.kind == .daily
        case .weekly: g.kind == .weekly
        case .longTerm: g.kind == .longTerm
        case .completed: g.isCompleted
        }
    }

    private var visible: [Goal] { store.goals.filter { matches($0, filter) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(icon: "scope", tint: Theme.purple, title: "Personal Goals & Targets",
                       badge: "\(store.goals.filter(\.isCompleted).count) Completed",
                       subtitle: "Daily habits anchor milestones, goals drive the destination") {
                Button { store.activeSheet = .goal(nil) } label: { Label("Create New Goal", systemImage: "plus") }
                    .buttonStyle(FilledButtonStyle(tint: Theme.purple))
            }

            HStack(spacing: 10) {
                ForEach(Filter.allCases) { f in
                    FilterChip(title: f.rawValue,
                               count: store.goals.filter { matches($0, f) }.count,
                               selected: filter == f) { filter = f }
                }
                Spacer()
            }

            if visible.isEmpty {
                EmptyState(icon: "scope", title: "No goals here yet",
                           message: "Create a goal to track a target and its progress.",
                           actionTitle: "Create New Goal") { store.activeSheet = .goal(nil) }
                    .card()
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(visible) { goal in GoalCard(goal: goal) }
                }
            }
        }
    }
}

struct GoalCard: View {
    @EnvironmentObject var store: AppStore
    let goal: Goal

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Pill(text: goal.kind.rawValue.uppercased(), fg: goal.kind.tagColors.fg, bg: goal.kind.tagColors.bg)
                Pill(text: goal.category)
                Spacer()
                Button { store.activeSheet = .goal(goal.id) } label: { Image(systemName: "pencil") }
                    .buttonStyle(.plain).foregroundStyle(Theme.muted)
                Button { store.remove(goal.id, \.goals) } label: { Image(systemName: "trash") }
                    .buttonStyle(.plain).foregroundStyle(Theme.muted)
            }
            Text(goal.title).font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !goal.detail.isEmpty {
                Text(goal.detail).font(.system(size: 14)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Progress").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
                    Spacer()
                    Text("\(Int(goal.progress * 100))%").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.green)
                }
                ProgressBar(value: goal.progress)
            }

            HStack(spacing: 8) {
                bumpButton("+10%", 0.10)
                bumpButton("+25%", 0.25)
                Spacer()
                Button { store.complete(goal) } label: { Label("Complete", systemImage: "checkmark.circle") }
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.green)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Capsule().fill(Theme.greenSoft))
            }

            Divider()
            HStack {
                Label("Target: \(goal.targetDate.dayKey)", systemImage: "calendar")
                    .font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted)
                Spacer()
                Text(goal.isCompleted ? "Completed" : "In Progress")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .padding(22)
        .card(radius: 22)
    }

    private func bumpButton(_ title: String, _ delta: Double) -> some View {
        Button { store.bump(goal, by: delta) } label: {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Capsule().fill(Color.white.opacity(0.6)))
        }
        .buttonStyle(.plain)
    }
}
