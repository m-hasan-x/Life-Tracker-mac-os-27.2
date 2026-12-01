import SwiftUI

/// Presents the right modal for `store.activeSheet`.
struct SheetRouter: View {
    let sheet: ActiveSheet

    var body: some View {
        switch sheet {
        case .passport: PassportSheet()
        case .profile: ProfileSheet()
        case .newHabit: NewHabitSheet()
        case .reset: ResetSheet()
        case .newGoal: NewGoalSheet()
        case .transaction: TransactionSheet()
        case .transfer: TransferSheet()
        }
    }
}

// MARK: - User Passport

struct PassportSheet: View {
    @State private var age = ""
    @State private var height = ""
    @State private var location = ""
    @State private var country = "United States"
    @State private var balances = ""
    @State private var targets = ""
    @EnvironmentObject var store: AppStore

    private let countries = ["United States", "Bangladesh", "United Kingdom", "India", "Canada", "Australia"]

    var body: some View {
        SheetContainer(title: "User Passport", subtitle: "Personal Profile", saveTitle: "Save passport", onSave: {}) {
            Text("Linked to \(store.userID)").font(.system(size: 13)).foregroundStyle(Theme.muted)

            HStack(spacing: 16) {
                Text("M").font(.system(size: 28, weight: .bold)).foregroundStyle(Theme.greenDark)
                    .frame(width: 80, height: 80)
                    .background(Circle().fill(Theme.greenSoft))
                    .overlay(Circle().stroke(Theme.greenBorder, lineWidth: 2))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Profile photo").font(.system(size: 16, weight: .bold))
                    Text("Optional, up to 2 MB.").font(.system(size: 13)).foregroundStyle(Theme.muted)
                    Button { } label: { Label("Choose image", systemImage: "camera") }
                        .buttonStyle(OutlineButtonStyle(tint: Theme.ink, fill: Theme.faint))
                }
                Spacer()
            }
            .padding(16).card(radius: 16)

            HStack(spacing: 16) {
                FormField(label: "Age") { TextField("Years", text: $age).inputField() }
                FormField(label: "Height (cm)") { TextField("e.g. 172", text: $height).inputField() }
            }
            FormField(label: "Location / address") {
                TextField("City, country (or general area)", text: $location).inputField()
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Academic Profile").font(.system(size: 17, weight: .bold))
                Text("Choose your country and academic track.").font(.system(size: 13)).foregroundStyle(Theme.muted)
                FormField(label: "Country") {
                    Picker("", selection: $country) { ForEach(countries, id: \.self) { Text($0) } }
                        .labelsHidden().frame(maxWidth: .infinity)
                }
            }
            .padding(16).card(radius: 16)

            FormField(label: "Current bank balances") {
                TextEditor(text: $balances).font(.system(size: 14)).frame(height: 80)
                    .padding(6).overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                Text("Optional. Include only details you are comfortable sharing with the app.")
                    .font(.system(size: 12)).foregroundStyle(Theme.muted)
            }
            FormField(label: "HSC science syllabus targets") {
                TextEditor(text: $targets).font(.system(size: 14)).frame(height: 80)
                    .padding(6).overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
            }
        }
        .frame(width: 560, height: 700)
    }
}

// MARK: - User Profile Settings

struct ProfileSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Image(systemName: "person").foregroundStyle(Theme.green)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.greenSoft))
                Text("User Profile Settings").font(.system(size: 19, weight: .bold))
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").foregroundStyle(Theme.muted) }.buttonStyle(.plain)
            }
            Divider()
            HStack(spacing: 16) {
                Text(String(name.prefix(1)).uppercased())
                    .font(.system(size: 36, weight: .bold)).foregroundStyle(Theme.greenDark)
                    .frame(width: 88, height: 88)
                    .background(Circle().fill(Theme.greenSoft))
                    .overlay(Circle().stroke(Theme.greenBorder, lineWidth: 2))
                Button { } label: { Label("Change Photo", systemImage: "camera") }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.ink, fill: Theme.faint))
            }
            FormField(label: "Display Name *") {
                TextField("Name", text: $name).inputField()
                Text("User ID: \(store.userID)").font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
            }
            HStack {
                stat("\(store.habits.count)", "HABITS")
                Divider().frame(height: 40)
                stat("\(store.routines.count)", "ROUTINES")
                Divider().frame(height: 40)
                stat("\(store.transactions.count)", "LEDGER")
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.canvas))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))

            HStack(spacing: 12) {
                Button("Cancel") { dismiss() }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.ink, fill: Theme.faint, fullWidth: true))
                Button { store.displayName = name; dismiss() } label: { Label("Save Changes", systemImage: "checkmark") }
                    .buttonStyle(FilledButtonStyle(fullWidth: true))
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Divider()
            Button { dismiss() } label: { Label("Sign Out Session", systemImage: "rectangle.portrait.and.arrow.right") }
                .buttonStyle(.plain).foregroundStyle(Theme.red).font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .frame(width: 440)
        .onAppear { name = store.displayName }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 22, weight: .bold, design: .monospaced))
            Text(label).font(.system(size: 11, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - New habit / goal

struct NewHabitSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var title = ""
    @State private var time = ""
    @State private var reference = ""

    var body: some View {
        SheetContainer(title: "New Habit", subtitle: "Daily Core Habits", saveTitle: "Add Habit",
                       canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            store.habits.append(Habit(title: title, timeRange: time.isEmpty ? "Anytime" : time,
                                      reference: reference.isEmpty ? "No reference" : reference,
                                      streak: 0, isDone: false))
        }) {
            FormField(label: "Habit title") { TextField("e.g. Morning stretch (10 Mins)", text: $title).inputField() }
            FormField(label: "Time window") { TextField("e.g. 06:30 AM - 06:40 AM", text: $time).inputField() }
            FormField(label: "Reference document") { TextField("e.g. Mobility Routine", text: $reference).inputField() }
        }
        .frame(width: 500, height: 440)
    }
}

struct NewGoalSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var kind: GoalKind = .daily
    @State private var category = ""
    @State private var title = ""
    @State private var detail = ""
    @State private var date = Date()

    private static let formatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f
    }()

    var body: some View {
        SheetContainer(title: "Create New Goal", subtitle: "Personal Goals & Targets", saveTitle: "Create Goal",
                       tint: Theme.purple, canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            store.goals.append(Goal(kind: kind, category: category.isEmpty ? "General" : category,
                                    title: title, detail: detail, progress: 0,
                                    target: Self.formatter.string(from: date)))
        }) {
            FormField(label: "Goal type") {
                Picker("", selection: $kind) { ForEach(GoalKind.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented).labelsHidden()
            }
            FormField(label: "Category") { TextField("e.g. Academic", text: $category).inputField() }
            FormField(label: "Title") { TextField("What do you want to achieve?", text: $title).inputField() }
            FormField(label: "Description") { TextField("Describe the outcome", text: $detail).inputField() }
            FormField(label: "Target date") { DatePicker("", selection: $date, displayedComponents: .date).labelsHidden() }
        }
        .frame(width: 520, height: 540)
    }
}

// MARK: - Money

struct TransactionSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var type: TxType = .expense
    @State private var amount = ""
    @State private var account = "Cash"
    @State private var category = ""
    @State private var date = Date()

    var body: some View {
        SheetContainer(title: "Record Transaction", subtitle: "Financial Ledger", saveTitle: "Save Transaction",
                       canSave: (Double(amount) ?? 0) > 0, onSave: {
            store.transactions.insert(Transaction(date: date, type: type, account: account,
                                                  category: category.isEmpty ? "General" : category,
                                                  amount: Double(amount) ?? 0), at: 0)
        }) {
            Picker("", selection: $type) { ForEach(TxType.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented).labelsHidden()
            FormField(label: "Amount (৳)") { TextField("0", text: $amount).inputField() }
            FormField(label: "Account / platform") {
                Picker("", selection: $account) { ForEach(store.accounts, id: \.self) { Text($0) } }
                    .labelsHidden().frame(maxWidth: .infinity)
            }
            FormField(label: "Category & purpose") { TextField("e.g. Books, Transport", text: $category).inputField() }
            FormField(label: "Date") { DatePicker("", selection: $date, displayedComponents: .date).labelsHidden() }
        }
        .frame(width: 500, height: 520)
    }
}

struct TransferSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var from = "Cash"
    @State private var to = "bKash"
    @State private var amount = ""

    var body: some View {
        SheetContainer(title: "Transfer Funds", subtitle: "Quick Transfer", saveTitle: "Transfer",
                       canSave: (Double(amount) ?? 0) > 0 && from != to, onSave: {
            store.transfer(from: from, to: to, amount: Double(amount) ?? 0)
        }) {
            FormField(label: "From") {
                Picker("", selection: $from) { ForEach(store.accounts, id: \.self) { Text($0) } }
                    .labelsHidden().frame(maxWidth: .infinity)
            }
            FormField(label: "To") {
                Picker("", selection: $to) { ForEach(store.accounts, id: \.self) { Text($0) } }
                    .labelsHidden().frame(maxWidth: .infinity)
            }
            FormField(label: "Amount (৳)") { TextField("0", text: $amount).inputField() }
        }
        .frame(width: 460, height: 420)
    }
}
