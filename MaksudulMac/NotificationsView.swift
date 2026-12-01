import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject var store: AppStore

    enum Filter: String, CaseIterable, Identifiable {
        case all = "All Alerts", unread = "Unread Only", habits = "Habits", goals = "Goals"
        case tasks = "Daily Tasks", study = "Study"
        var id: String { rawValue }
    }

    @State private var filter: Filter = .all
    @State private var showPrefs = false

    private var visible: [AppNotification] {
        store.notifications.filter { n in
            switch filter {
            case .all: true
            case .unread: n.unread
            case .habits: n.kind == .habits
            case .goals: n.kind == .goals
            case .tasks: n.kind == .tasks
            case .study: n.kind == .study
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(icon: "bell", title: "Notifications & Reminders",
                       badge: "\(store.unreadCount) Unread",
                       subtitle: "Daily habit cues, goal target deadlines, and scheduled study check-ins") {
                HStack(spacing: 10) {
                    Button { store.markAllRead() } label: { Label("Mark All Read", systemImage: "checkmark.circle") }
                        .buttonStyle(OutlineButtonStyle(tint: Theme.greenDark))
                    Button { showPrefs = true } label: { Label("Preferences", systemImage: "slider.horizontal.3") }
                        .buttonStyle(OutlineButtonStyle(tint: Theme.ink))
                        .popover(isPresented: $showPrefs) {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Alert Preferences").font(.headline)
                                Toggle("Play sound for alerts", isOn: $store.settings.soundEnabled)
                                Text("Default alert sound").font(.system(size: 13, weight: .semibold))
                                SoundPickerView(choice: $store.settings.defaultSound)
                                Text("Create study reminders in Study & Plan.")
                                    .font(.system(size: 12)).foregroundStyle(Theme.muted)
                            }
                            .padding(18).frame(width: 300)
                        }
                }
            }

            HStack(spacing: 10) {
                ForEach(Filter.allCases) { f in
                    FilterChip(title: f.rawValue, selected: filter == f) { filter = f }
                }
                Spacer()
                Button { store.notifications.removeAll() } label: { Label("Clear Feed", systemImage: "trash") }
                    .buttonStyle(.plain)
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
            }

            VStack(spacing: 16) {
                ForEach(visible) { n in NotificationRow(n: n) }
                if visible.isEmpty {
                    EmptyState(icon: "bell", title: "You're all caught up",
                               message: "Reminders, goal completions and finished study sessions will appear here.")
                        .card()
                }
            }
        }
    }
}

struct NotificationRow: View {
    @EnvironmentObject var store: AppStore
    let n: AppNotification

    var body: some View {
        Button { store.markRead(n) } label: {
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: n.kind.icon)
                    .font(.system(size: 17)).foregroundStyle(n.kind.tint)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.6)))
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(n.title).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                        if n.unread { Circle().fill(Color(hex: 0x34B27B)).frame(width: 9, height: 9) }
                    }
                    Text(n.message).font(.system(size: 15)).foregroundStyle(Theme.ink.opacity(0.75))
                    Label(n.date.stamp, systemImage: "clock")
                        .font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Button { store.remove(n.id, \.notifications) } label: { Image(systemName: "xmark") }
                    .buttonStyle(.plain).foregroundStyle(Theme.muted)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(border: n.unread ? Theme.greenBorder : Theme.glassBorder, radius: 20, lineWidth: n.unread ? 1.5 : 1)
        }
        .buttonStyle(.plain)
    }
}

/// Pick a macOS system sound or import your own audio file (used by reminders and preferences).
struct SoundPickerView: View {
    @EnvironmentObject var store: AppStore
    @Binding var choice: SoundChoice

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Picker("", selection: $choice) {
                    Section("System Sounds") {
                        ForEach(SoundManager.systemSounds, id: \.self) { Text($0).tag(SoundChoice.system($0)) }
                    }
                    if !store.settings.customSounds.isEmpty {
                        Section("Imported") {
                            ForEach(store.settings.customSounds, id: \.self) { Text($0).tag(SoundChoice.custom($0)) }
                        }
                    }
                }
                .labelsHidden()
                Button { SoundManager.play(choice) } label: { Image(systemName: "play.fill") }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.green))
            }
            Button {
                if let file = SoundManager.importSound() {
                    if !store.settings.customSounds.contains(file) { store.settings.customSounds.append(file) }
                    choice = .custom(file)
                }
            } label: { Label("Import Audio File…", systemImage: "square.and.arrow.down") }
                .buttonStyle(.plain).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.purple)
        }
    }
}
