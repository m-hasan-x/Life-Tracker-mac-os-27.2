import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject var store: AppStore

    enum Range: String, CaseIterable, Identifiable {
        case week = "Past 7 Days", month = "Past 30 Days", all = "All Time"
        var id: String { rawValue }
    }

    @State private var range: Range = .week

    private let heatColumns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 10)

    private var rangeDays: Int? {
        switch range {
        case .week: 7
        case .month: 30
        case .all: nil
        }
    }

    private var weekDates: [Date] { store.lastDays(7) }
    private var monthDates: [Date] { store.lastDays(30) }

    private var timeTotals: [(String, Double)] {
        [("Sleep", store.routines.map(\.sleep).reduce(0, +)),
         ("Study", store.routines.map(\.study).reduce(0, +)),
         ("Work", store.routines.map(\.work).reduce(0, +))]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(icon: "chart.bar", solid: true, title: "History & Progress Analytics",
                       subtitle: "Audit trail, habit completion trends, and milestone statistics") {
                HStack(spacing: 4) {
                    ForEach(Range.allCases) { r in
                        Button { withAnimation(Theme.spring) { range = r } } label: {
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
                .background(Capsule().fill(Color.black.opacity(0.05)))
            }

            HStack(spacing: 20) {
                statCard("TOTAL CHECK-INS", "checkmark.circle", Theme.green) {
                    valueLine("\(store.totalCheckIns(days: rangeDays))", " Committed", Theme.green)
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
                        Text(store.topHabit == nil ? "Add a habit to begin" : "Highest Consistency")
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.purple)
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
        let counts = weekDates.map { store.checkIns(on: $0) }
        let maxValue = max(counts.max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("7-Day Completion Velocity").font(.system(size: 17, weight: .bold))
                    Text("Habits completed per day over the past week").font(.system(size: 13)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Pill(text: "\(counts.reduce(0, +)) Check-ins", fg: Theme.greenDark, bg: Theme.greenSoft)
            }
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(Array(weekDates.enumerated()), id: \.offset) { i, date in
                    VStack(spacing: 10) {
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Color.black.opacity(0.06))
                            Capsule()
                                .fill(LinearGradient(colors: [Color(hex: 0x5ED3B3), Theme.green], startPoint: .top, endPoint: .bottom))
                                .frame(height: counts[i] == 0 ? 12 : max(12, 200 * CGFloat(counts[i]) / CGFloat(maxValue)))
                        }
                        .frame(height: 200)
                        Text(date.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.muted)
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
        let heat = monthDates.map { store.checkIns(on: $0) }
        return VStack(alignment: .leading, spacing: 18) {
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
        case 0: Color.black.opacity(0.06)
        case 1...2: Color(hex: 0xB7EBD3)
        case 3...4: Color(hex: 0x5ED3B3)
        default: Theme.green
        }
    }

    private var domainCard: some View {
        let maxValue = max(timeTotals.map(\.1).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Life Domain Focus Distribution").font(.system(size: 17, weight: .bold))
                Text("Hours logged in your Daily Routine entries (sleep, study, work)")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            if store.routines.isEmpty {
                Text("Add Daily Routine entries to see how your time is distributed.")
                    .font(.system(size: 14)).foregroundStyle(Theme.muted)
            } else {
                ForEach(timeTotals, id: \.0) { name, hours in
                    HStack(spacing: 14) {
                        Text(name).font(.system(size: 14, weight: .semibold)).frame(width: 110, alignment: .leading)
                        ProgressBar(value: hours / maxValue, tint: Theme.green, height: 10)
                        Text(String(format: "%.1fh", hours))
                            .font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted)
                            .frame(width: 60, alignment: .trailing)
                    }
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 22)
    }
}
