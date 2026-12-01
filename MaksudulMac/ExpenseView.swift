import SwiftUI

struct ExpenseView: View {
    @EnvironmentObject var store: AppStore

    enum Filter: String, CaseIterable, Identifiable {
        case all = "All Records", expenses = "Expenses Only", income = "Income Only"
        var id: String { rawValue }
    }

    @State private var filter: Filter = .all
    @State private var query = ""

    private var rows: [Transaction] {
        store.transactions.filter { t in
            let typeOK = switch filter {
            case .all: true
            case .expenses: t.type == .expense
            case .income: t.type == .income
            }
            return typeOK && (query.isEmpty
                || t.category.localizedCaseInsensitiveContains(query)
                || t.account.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        VStack(spacing: 22) {
            PageHeader(icon: "dollarsign.square", solid: true, title: "Expense Tracker & Financial Ledger",
                       subtitle: "Record daily expenses, track cashflow, and monitor real-time net balances") {
                Button { store.activeSheet = .transaction } label: { Label("Record Transaction", systemImage: "plus") }
                    .buttonStyle(FilledButtonStyle())
            }

            HStack(spacing: 20) {
                summary("TOTAL INFLOW / INCOME", "chart.line.uptrend.xyaxis", Theme.green,
                        "+" + formatTaka(store.totalIncome), Theme.green, store.totalIncome)
                summary("TOTAL OUTFLOW / EXPENSES", "chart.line.downtrend.xyaxis", Theme.red,
                        "−" + formatTaka(store.totalExpense), Theme.red, store.totalExpense)
                summary("REMAINING NET BALANCE", "dollarsign", Theme.green,
                        formatTaka(store.netBalance), Theme.ink, store.netBalance)
            }

            HStack(spacing: 10) {
                ForEach(Filter.allCases) { f in
                    FilterChip(title: f.rawValue, selected: filter == f) { filter = f }
                }
                Spacer()
                SearchField(prompt: "Search transactions...", text: $query).frame(width: 300)
            }
            .padding(16).card()

            ledger
        }
    }

    private func summary(_ title: String, _ icon: String, _ tint: Color,
                         _ value: String, _ valueTint: Color, _ taka: Double) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title).font(.system(size: 12, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
                Spacer()
                Image(systemName: icon).foregroundStyle(tint)
            }
            Text(value).font(.system(size: 32, weight: .bold, design: .monospaced)).foregroundStyle(valueTint)
            Text("≈ $" + String(format: "%.2f", abs(taka) / store.usdRate) + " USD")
                .font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 22)
    }

    private var ledger: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Transaction History").font(.system(size: 18, weight: .bold))
                Spacer()
                Text("\(rows.count) entries").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            .padding(.bottom, 16)

            HStack(spacing: 12) {
                head("DATE", 110); head("TYPE", 100); head("ACCOUNT / PLATFORM", nil)
                head("CATEGORY & PURPOSE", nil); head("RECEIPT", 80)
                head("AMOUNT", 110, .trailing); head("ACTIONS", 70, .trailing)
            }
            .padding(.bottom, 10)
            Divider()

            if rows.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "dollarsign.square").font(.system(size: 38)).foregroundStyle(Theme.muted.opacity(0.35))
                    Text("No transactions found").font(.system(size: 16, weight: .semibold))
                    Text("Click \"Record Transaction\" above to add your first expense or income.")
                        .font(.system(size: 14)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, minHeight: 220)
            } else {
                ForEach(rows) { t in
                    HStack(spacing: 12) {
                        Text(t.date, format: .dateTime.year().month().day())
                            .font(.system(size: 13, design: .monospaced)).frame(width: 110, alignment: .leading)
                        Pill(text: t.type.rawValue,
                             fg: t.type == .income ? Theme.greenDark : Theme.red,
                             bg: t.type == .income ? Theme.greenSoft : Theme.red.opacity(0.1))
                            .frame(width: 100, alignment: .leading)
                        Text(t.account).frame(maxWidth: .infinity, alignment: .leading)
                        Text(t.category).frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "paperclip").foregroundStyle(Theme.muted).frame(width: 80, alignment: .leading)
                        Text((t.type == .income ? "+" : "−") + formatTaka(t.amount))
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(t.type == .income ? Theme.green : Theme.red)
                            .frame(width: 110, alignment: .trailing)
                        Button { store.transactions.removeAll { $0.id == t.id } } label: { Image(systemName: "trash") }
                            .buttonStyle(.plain).foregroundStyle(Theme.muted).frame(width: 70, alignment: .trailing)
                    }
                    .font(.system(size: 14))
                    .padding(.vertical, 12)
                    Divider()
                }
            }
        }
        .padding(24)
        .card(radius: 22)
    }

    private func head(_ title: String, _ width: CGFloat?, _ align: Alignment = .leading) -> some View {
        Text(title).font(.system(size: 12, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
            .frame(width: width, alignment: align)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: align)
    }
}
