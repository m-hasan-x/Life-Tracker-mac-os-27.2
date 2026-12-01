import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject var store: AppStore

    enum Range: String, CaseIterable, Identifiable {
        case week = "Past 7 Days", month = "Past 30 Days", all = "All Time"
        var id: String { rawValue }
    }

    @State private var range: Range = .week

    private let weekdays = ["Wed", "Thu", "Fri", "Sat", "Sun", "Mon", "Tue"]
    private let domains: [(String, Int)] = [("Work", 2), ("Mind", 2), ("Body", 1), ("Mindfulness", 1)] // sample
    private let heatColumns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 10)

    private var velocity: [Int] { [0, 0, 0, 0, 0, 0, store.completedHabits] }
    private var heat: [Int] { (0..<30).map { $0 == 29 ? store.completedHabits : 0 } }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(icon: "chart.bar", solid: true, title: "History & Progress Analytics",
                       subtitle: "Audit trail, habit completion trends, and milestone statistics") {
                HStack(spacing: 4) {
                    ForEach(Range.allCases) { r in
                        Button { range = r } label: {
                            Text(r.rawValue).font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(range == r ? Theme.greenDark : Theme.muted)
                                .padding(.horizontal, 16).padding(.vertical, 9)
                                .background(Capsule().fill(range == r ? Color.white : Color.clear)
                                    .shadow(color: .black.opacity(range == r ? 0.08 : 0), radius: 3, y: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(Capsule().fill(Theme.faint))
            }

            HStack(spacing: 20) {
                statCard("TOTAL CHECK-INS", "checkmark.circle", Theme.green) {
                    valueLine("\(store.completedHabits)", " Committed", Theme.green)
                }
                statCard("LONGEST STREAK", "flame", Theme.orange) {
                    valueLine("\(store.longestStreak)", " Days Active", Theme.orange)
                }
                statCard("AVERAGE STREAK", "chart.line.uptrend.xyaxis", Theme.green) {
                    valueLine(String(format: "%.1f", store.averageStreak), " Days / Habit", Theme.muted)
                }
                statCard("TOP PERFORMING", "rosette", Theme.purple) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.topHabit?.title ?? "—").font(.system(size: 17, weight: .bold)).lineLimit(1)
                        Text("Highest Consistency").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.purple)
                    }
                }
            }

            HStack(alignment: .top, spacing: 20) {
                velocityCard
                heatmapCard
            }
            domainCard
        }
    }

    // MARK: Pieces

    private func statCard<C: View>(_ title: String, _ icon: String, _ tint: Color, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title).font(.system(size: 12, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
                Spacer()
                Image(systemName: icon).foregroundStyle(tint)
            }
            content()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func valueLine(_ value: String, _ unit: String, _ unitTint: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(value).font(.system(size: 30, weight: .bold, design: .monospaced))
            Text(unit).font(.system(size: 14, weight: .semibold)).foregroundStyle(unitTint)
        }
    }

    private var velocityCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("7-Day Completion Velocity").font(.system(size: 17, weight: .bold))
                    Text("Habits completed per day over the past week").font(.system(size: 13)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Pill(text: "\(velocity.reduce(0, +)) Check-ins", fg: Theme.greenDark, bg: Theme.greenSoft)
            }
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { i, day in
                    let value = velocity[i]
                    let maxValue = max(velocity.max() ?? 1, 1)
                    VStack(spacing: 10) {
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Theme.faint)
                            Capsule()
                                .fill(LinearGradient(colors: [Color(hex: 0x5ED3B3), Theme.green], startPoint: .top, endPoint: .bottom))
                                .frame(height: max(12, 200 * CGFloat(value) / CGFloat(maxValue)))
                        }
                        .frame(height: 200)
                        Text(day).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Divider()
            HStack {
                Text("Past 7 days performance").font(.system(size: 13)).foregroundStyle(Theme.muted)
                Spacer()
                Circle().fill(Theme.green).frame(width: 8, height: 8)
                Text("Today").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .card(radius: 22)
    }

    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("30-Day Consistency Heatmap").font(.system(size: 17, weight: .bold))
                    Text("Activity density pattern over the last month").font(.system(size: 13)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text("1 Month Scope").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            LazyVGrid(columns: heatColumns, spacing: 14) {
                ForEach(Array(heat.enumerated()), id: \.offset) { _, value in
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(heatColor(value))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.line.opacity(value == 0 ? 1 : 0)))
                        .overlay(Text(value > 0 ? "\(value)" : "").font(.system(size: 12, weight: .bold)).foregroundStyle(.white))
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            Divider()
            HStack(spacing: 8) {
                Text("Less Active").font(.system(size: 13)).foregroundStyle(Theme.muted)
                Spacer()
                ForEach([0, 1, 3, 5], id: \.self) { v in
                    RoundedRectangle(cornerRadius: 4).fill(heatColor(v)).frame(width: 18, height: 18)
                }
                Spacer()
                Text("More Active").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .card(radius: 22)
    }

    private func heatColor(_ v: Int) -> Color {
        switch v {
        case 0: Theme.faint
        case 1...2: Color(hex: 0xB7EBD3)
        case 3...4: Color(hex: 0x5ED3B3)
        default: Theme.green
        }
    }

    private var domainCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Life Domain Focus Distribution").font(.system(size: 17, weight: .bold))
                Text("Check-in distribution across work, mind, body, and mindfulness")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            let total = Double(max(domains.map(\.1).reduce(0, +), 1))
            ForEach(domains, id: \.0) { name, count in
                HStack(spacing: 14) {
                    Text(name).font(.system(size: 14, weight: .semibold)).frame(width: 110, alignment: .leading)
                    ProgressBar(value: Double(count) / total, tint: Theme.green, height: 10)
                    Text("\(count)").font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted).frame(width: 30)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 22)
    }
}
