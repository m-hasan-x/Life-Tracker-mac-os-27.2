import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @State private var selection: Workspace = .habits

    var body: some View {
        VStack(spacing: 0) {
            TopBar(selection: $selection)
            Divider()
            HStack(spacing: 0) {
                Sidebar(selection: $selection)
                    .frame(width: 270)
                ScrollView {
                    detail
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .background(Theme.canvas)
            }
        }
        .background(Color.white)
        .sheet(item: $store.activeSheet) { sheet in
            SheetRouter(sheet: sheet)
        }
    }

    @ViewBuilder private var detail: some View {
        switch selection {
        case .habits: HabitTrackerView()
        case .goals: GoalsView()
        case .analytics: AnalyticsView()
        case .speaking: SpeakingView()
        case .growth: GrowthTipsView()
        case .notifications: NotificationsView()
        case .expenses: ExpenseView()
        case .study: StudyView()
        case .routine: RoutineView()
        }
    }
}

// MARK: - Top bar

struct TopBar: View {
    @EnvironmentObject var store: AppStore
    @Binding var selection: Workspace

    var body: some View {
        HStack(spacing: 18) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 22)).foregroundStyle(Color.white)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.green))
            VStack(alignment: .leading, spacing: 2) {
                Text("Maksudul").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                Text("PRODUCTIVITY OS").font(.system(size: 11, weight: .bold)).tracking(1.5).foregroundStyle(Theme.green)
            }
            ClockPill()
            Spacer()
            vault
            Spacer()
            Button { selection = .notifications } label: {
                Image(systemName: "bell")
                    .font(.system(size: 16)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white))
                    .overlay(Circle().stroke(Theme.line))
                    .overlay(alignment: .topTrailing) {
                        if store.unreadCount > 0 {
                            Text("\(store.unreadCount)")
                                .font(.system(size: 10, weight: .bold)).foregroundStyle(Color.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color(hex: 0xF0707F)))
                                .offset(x: 4, y: -4)
                        }
                    }
            }
            .buttonStyle(.plain)
            Button { store.activeSheet = .passport } label: {
                Label("Passport", systemImage: "person")
            }
            .buttonStyle(OutlineButtonStyle(tint: Theme.ink, fill: .white))
            Button { store.activeSheet = .profile } label: {
                HStack(spacing: 10) {
                    Text(String(store.displayName.prefix(1)).uppercased())
                        .font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.greenDark)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.greenSoft))
                        .overlay(Circle().stroke(Theme.greenBorder, lineWidth: 2))
                    Text(store.displayName).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24).padding(.vertical, 14)
        .background(Color.white)
    }

    private var vault: some View {
        HStack(spacing: 12) {
            Image(systemName: "dollarsign.circle").foregroundStyle(Theme.orange)
            Text("Asset Vault:").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.ink.opacity(0.7))
            Text(store.vaultHidden ? "••••••" : formatTaka(store.netBalance))
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .frame(minWidth: 70, alignment: .leading)
            Button { store.vaultHidden.toggle() } label: {
                Image(systemName: store.vaultHidden ? "eye" : "eye.slash").foregroundStyle(Theme.muted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 22).padding(.vertical, 12)
        .background(Capsule().fill(Color.white))
        .overlay(Capsule().stroke(Theme.line))
    }
}

struct ClockPill: View {
    private static let formatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "hh:mm:ss a"; return f
    }()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            HStack(spacing: 8) {
                Image(systemName: "clock").foregroundStyle(Theme.muted)
                Text(Self.formatter.string(from: ctx.date))
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.ink.opacity(0.8))
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.faint))
        }
    }
}

// MARK: - Sidebar

struct Sidebar: View {
    @EnvironmentObject var store: AppStore
    @Binding var selection: Workspace

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("WORKSPACES")
                .font(.system(size: 12, weight: .bold)).tracking(1.5)
                .foregroundStyle(Theme.muted.opacity(0.8))
                .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 8)

            ForEach(Workspace.allCases) { ws in
                row(ws)
            }
            Spacer()
            quickTransfer
        }
        .padding(.horizontal, 14).padding(.bottom, 18)
        .background(LinearGradient(colors: [Color.white, Theme.canvas], startPoint: .top, endPoint: .bottom))
        .overlay(alignment: .trailing) { Rectangle().fill(Theme.line).frame(width: 1) }
    }

    private func row(_ ws: Workspace) -> some View {
        let selected = selection == ws
        return Button { selection = ws } label: {
            HStack(spacing: 14) {
                Image(systemName: ws.icon).font(.system(size: 16)).frame(width: 22)
                Text(ws.rawValue).font(.system(size: 15, weight: .semibold))
                Spacer()
                if ws == .notifications, store.unreadCount > 0 {
                    Text("\(store.unreadCount)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(selected ? Theme.ink : Color.white)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(selected ? Color.white : Color(hex: 0xE5484D)))
                }
            }
            .foregroundStyle(selected ? Color.white : Theme.ink.opacity(0.75))
            .padding(.horizontal, 18).padding(.vertical, 13)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(selected ? ws.accent : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var quickTransfer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Quick Transfer", systemImage: "arrow.left.arrow.right")
                .font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.greenDark)
            Text("Move funds between your configured accounts.")
                .font(.system(size: 13)).foregroundStyle(Theme.muted)
            Button { store.activeSheet = .transfer } label: {
                Label("Transfer Funds", systemImage: "plus")
            }
            .buttonStyle(FilledButtonStyle(fullWidth: true))
            .padding(.top, 4)
        }
        .padding(18)
        .card(border: Theme.greenBorder.opacity(0.7), radius: 18)
    }
}
