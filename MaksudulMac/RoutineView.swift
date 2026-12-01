import SwiftUI

struct RoutineView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Routine & Reflection Logs").font(.system(size: 22, weight: .bold))
                    Text("Chronological day reviews automatically synced with your study sessions and habits")
                        .font(.system(size: 14)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Label("Auto-Sync Active", systemImage: "sparkles")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.purple)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(Capsule().fill(Theme.purpleSoft))
                    .overlay(Capsule().stroke(Theme.purple.opacity(0.25)))
            }

            ForEach(store.routines) { log in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(log.date).font(.system(size: 17, weight: .bold, design: .monospaced))
                        Spacer()
                        HStack(spacing: 18) {
                            Text(String(format: "Sleep: %.1fh", log.sleep)).foregroundStyle(Theme.muted)
                            Text(String(format: "Study: %.1fh", log.study)).foregroundStyle(Theme.green)
                            Text(String(format: "Work: %.1fh", log.work)).foregroundStyle(Theme.purple)
                        }
                        .font(.system(size: 15, weight: .bold))
                    }
                    Divider().padding(.vertical, 6)
                    line("Timeline:", log.timeline, Theme.ink)
                    line("Study Notes:", log.studyNotes, Theme.ink)
                    line("Diet & Health:", log.diet, Theme.muted)
                    line("Daily Insight:", log.insight, Theme.purple, labelTint: Theme.purple)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.canvas))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line))
            }
        }
        .padding(24)
        .card(radius: 24)
    }

    private func line(_ label: String, _ text: String, _ tint: Color, labelTint: Color = Theme.ink) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(label).fontWeight(.bold).foregroundStyle(labelTint)
            Text(text).foregroundStyle(tint)
        }
        .font(.system(size: 15))
    }
}
