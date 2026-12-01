import SwiftUI

struct GrowthTipsView: View {
    @EnvironmentObject var store: AppStore
    @State private var category: TipCategory?   // nil == All Insights
    @State private var query = ""

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20, alignment: .top), count: 2)

    private var visible: [GrowthTip] {
        store.tips.filter { tip in
            (category == nil || tip.category == category) &&
            (query.isEmpty || tip.title.localizedCaseInsensitiveContains(query) || tip.body.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        VStack(spacing: 22) {
            hero
            HStack(spacing: 10) {
                FilterChip(title: "All Insights", icon: "sparkles", selected: category == nil, selectedFill: Theme.green) { category = nil }
                ForEach(TipCategory.allCases) { c in
                    FilterChip(title: c.rawValue, icon: c.icon, selected: category == c, selectedFill: Theme.green) { category = c }
                }
                Spacer()
                SearchField(prompt: "Search insights...", text: $query).frame(width: 300)
            }
            .padding(16)
            .card()

            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(visible) { tip in TipCard(tip: tip) }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Daily Personal Growth Guidance", systemImage: "sparkles")
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Capsule().fill(.white.opacity(0.2)))
            Text("Micro-Insights for Macro Performance")
                .font(.system(size: 38, weight: .bold)).foregroundStyle(.white)
            Text("Curated frameworks to sharpen your communication, maintain laser productivity, and transform daily habits into long-term personal mastery.")
                .font(.system(size: 17)).foregroundStyle(.white.opacity(0.9))
                .frame(maxWidth: 800, alignment: .leading)
            HStack(spacing: 18) {
                Button { } label: { Label("Record Personal Principle", systemImage: "plus") }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.greenDark, fill: .white))
                Label("\(store.tips.count) actionable principles available", systemImage: "clock")
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.9))
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: 0x3F9668), Color(hex: 0x2F7F8F)], startPoint: .topLeading, endPoint: .bottomTrailing)))
    }
}

struct TipCard: View {
    @EnvironmentObject var store: AppStore
    let tip: GrowthTip

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Pill(text: tip.category.badge, fg: tip.category.tint, bg: tip.category.tint.opacity(0.12))
                Spacer()
                Button {
                    if let i = store.tips.firstIndex(where: { $0.id == tip.id }) { store.tips[i].bookmarked.toggle() }
                } label: {
                    Image(systemName: tip.bookmarked ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(tip.bookmarked ? Theme.green : Theme.muted)
                }
                .buttonStyle(.plain)
            }
            Text(tip.title).font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(tip.body).font(.system(size: 15)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 6) {
                Label("Actionable Next Step:", systemImage: "checkmark.circle")
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.greenDark)
                Text(tip.action).font(.system(size: 14)).foregroundStyle(Theme.greenDark.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.greenSoft))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.greenBorder.opacity(0.6)))
        }
        .padding(24)
        .card(radius: 22)
    }
}
