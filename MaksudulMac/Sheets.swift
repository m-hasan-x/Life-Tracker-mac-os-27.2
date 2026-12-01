import SwiftUI

/// Presents the right glass modal for `store.activeSheet`.
struct SheetRouter: View {
    let sheet: ActiveSheet

    var body: some View {
        switch sheet {
        case .profile: ProfileSheet()
        case .habit: NewHabitSheet()
        case .reset: ResetSheet()
        case .transaction: TransactionSheet()
        case .goal(let id): GoalSheet(id: id)
        case .book(let id): BookSheet(id: id)
        case .chapter(let bookID, let chapterID): ChapterSheet(bookID: bookID, chapterID: chapterID)
        case .tip(let id): TipSheet(id: id)
        case .routine(let id): RoutineSheet(id: id)
        case .reminder(let id): ReminderSheet(id: id)
        case .attachment: EmptyView()
        }
    }
}

// MARK: - Profile

struct ProfileSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var name = ""
    @State private var username = ""
    @State private var photo: Data?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Image(systemName: "person").foregroundStyle(Theme.green)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.greenSoft))
                Text("User Profile Settings").font(.system(size: 19, weight: .bold))
                Spacer()
                Button { store.activeSheet = nil } label: { Image(systemName: "xmark").foregroundStyle(Theme.muted) }
                    .buttonStyle(.plain)
            }
            Divider()
            HStack(spacing: 16) {
                AvatarView(data: photo, initial: name, size: 88)
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        if let data = ImagePicker.pickProfileImageData() { photo = data }
                    } label: {
                        Label(photo == nil ? "Add Profile Pic" : "Change Profile Pic", systemImage: "camera")
                    }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.ink))
                    if photo != nil {
                        Button("Remove photo") { photo = nil }
                            .buttonStyle(.plain).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.red)
                    }
                }
            }
            FormField(label: "Display Name *") { TextField("Name", text: $name).inputField() }
            FormField(label: "Username / Email") { TextField("Optional", text: $username).inputField() }

            HStack {
                stat("\(store.habits.count)", "HABITS")
                Divider().frame(height: 40)
                stat("\(store.routines.count)", "ROUTINES")
                Divider().frame(height: 40)
                stat("\(store.transactions.count)", "LEDGER")
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.5)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.glassBorder))

            HStack(spacing: 12) {
                Button("Cancel") { store.activeSheet = nil }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.ink, fullWidth: true))
                    .keyboardShortcut(.cancelAction)
                Button {
                    store.updateProfile(name: name.trimmingCharacters(in: .whitespaces),
                                        username: username.trimmingCharacters(in: .whitespaces), photo: photo)
                    store.activeSheet = nil
                } label: { Label("Save Changes", systemImage: "checkmark") }
                .buttonStyle(FilledButtonStyle(fullWidth: true))
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .keyboardShortcut(.defaultAction)
            }
            Divider()
            Button { store.signOut() } label: { Label("Sign Out Session", systemImage: "rectangle.portrait.and.arrow.right") }
                .buttonStyle(.plain).foregroundStyle(Theme.red).font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .frame(width: 460)
        .glassModal()
        .onAppear {
            name = store.profile?.name ?? ""
            username = store.profile?.username ?? ""
            photo = store.profile?.photoData
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 22, weight: .bold, design: .monospaced))
            Text(label).font(.system(size: 11, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Habit

struct NewHabitSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var title = ""
    @State private var time = ""
    @State private var reference = ""

    var body: some View {
        SheetContainer(title: "New Habit", subtitle: "Daily Core Habits", saveTitle: "Add Habit",
                       canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            store.habits.append(Habit(title: title, timeRange: time.isEmpty ? "Anytime" : time,
                                      reference: reference.isEmpty ? "No reference" : reference))
        }) {
            FormField(label: "Habit title") { TextField("e.g. Morning stretch (10 Mins)", text: $title).inputField() }
            FormField(label: "Time window") { TextField("e.g. 06:30 AM - 06:40 AM", text: $time).inputField() }
            FormField(label: "Reference document") { TextField("e.g. Mobility Routine", text: $reference).inputField() }
        }
        .frame(width: 500, height: 440)
    }
}

// MARK: - Goal (new / edit)

struct GoalSheet: View {
    @EnvironmentObject var store: AppStore
    let id: UUID?
    @State private var kind: GoalKind = .daily
    @State private var category = ""
    @State private var title = ""
    @State private var detail = ""
    @State private var progress = 0.0
    @State private var date = Date()

    var body: some View {
        SheetContainer(title: id == nil ? "Create New Goal" : "Edit Goal", subtitle: "Personal Goals & Targets",
                       saveTitle: id == nil ? "Create Goal" : "Save Goal", tint: Theme.purple,
                       canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            var goal = Goal(kind: kind, category: category.isEmpty ? "General" : category,
                            title: title, detail: detail, progress: progress, targetDate: date)
            if let id { goal.id = id }
            store.upsert(goal, \.goals)
        }) {
            FormField(label: "Goal type") {
                Picker("", selection: $kind) { ForEach(GoalKind.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented).labelsHidden()
            }
            FormField(label: "Category") { TextField("e.g. Academic", text: $category).inputField() }
            FormField(label: "Title") { TextField("What do you want to achieve?", text: $title).inputField() }
            FormField(label: "Description") { TextField("Describe the outcome", text: $detail).inputField() }
            FormField(label: "Progress: \(Int(progress * 100))%") { Slider(value: $progress, in: 0...1, step: 0.05) }
            FormField(label: "Target date") { DatePicker("", selection: $date, displayedComponents: .date).labelsHidden() }
        }
        .frame(width: 520, height: 600)
        .onAppear {
            guard let id, let g = store.goals.first(where: { $0.id == id }) else { return }
            kind = g.kind; category = g.category; title = g.title; detail = g.detail
            progress = g.progress; date = g.targetDate
        }
    }
}

// MARK: - Transaction

struct TransactionSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var type: TxType = .expense
    @State private var amount = ""
    @State private var account = ""
    @State private var category = ""
    @State private var date = Date()

    var body: some View {
        SheetContainer(title: "Record Transaction", subtitle: "Financial Ledger", saveTitle: "Save Transaction",
                       canSave: (Double(amount) ?? 0) > 0, onSave: {
            store.transactions.insert(Transaction(date: date, type: type,
                                                  account: account.isEmpty ? "Cash" : account,
                                                  category: category.isEmpty ? "General" : category,
                                                  amount: Double(amount) ?? 0), at: 0)
        }) {
            Picker("", selection: $type) { ForEach(TxType.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented).labelsHidden()
            FormField(label: "Amount (৳)") { TextField("0", text: $amount).inputField() }
            FormField(label: "Account / platform") { TextField("e.g. Cash, bKash, Bank", text: $account).inputField() }
            FormField(label: "Category & purpose") { TextField("e.g. Books, Transport", text: $category).inputField() }
            FormField(label: "Date") { DatePicker("", selection: $date, displayedComponents: .date).labelsHidden() }
        }
        .frame(width: 500, height: 520)
    }
}

// MARK: - Book & chapter

struct BookSheet: View {
    @EnvironmentObject var store: AppStore
    let id: UUID?
    @State private var name = ""
    @State private var colorIndex = 0
    @State private var targetText = ""

    var body: some View {
        SheetContainer(title: id == nil ? "Add Book" : "Edit Book", subtitle: "Study & Plan",
                       saveTitle: id == nil ? "Add Book" : "Save Book", tint: Theme.purple,
                       canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            var book = Textbook(name: name.trimmingCharacters(in: .whitespaces),
                                colorIndex: colorIndex, targetHours: Double(targetText) ?? 0)
            if let id, let existing = store.books.first(where: { $0.id == id }) {
                book.id = id
                book.chapters = existing.chapters
            }
            store.upsert(book, \.books)
        }) {
            FormField(label: "Book name") { TextField("e.g. Physics 1st Paper", text: $name).inputField() }
            FormField(label: "Target study hours for this book") { TextField("e.g. 40", text: $targetText).inputField() }
            FormField(label: "Color") {
                HStack(spacing: 10) {
                    ForEach(Textbook.palette.indices, id: \.self) { i in
                        Circle().fill(Textbook.palette[i]).frame(width: 28, height: 28)
                            .overlay(Circle().stroke(Color.white, lineWidth: colorIndex == i ? 3 : 0))
                            .shadow(color: .black.opacity(colorIndex == i ? 0.3 : 0), radius: 3)
                            .onTapGesture { colorIndex = i }
                    }
                }
            }
        }
        .frame(width: 480, height: 440)
        .onAppear {
            guard let id, let b = store.books.first(where: { $0.id == id }) else { return }
            name = b.name; colorIndex = b.colorIndex
            targetText = b.targetHours == 0 ? "" : String(b.targetHours)
        }
    }
}

struct ChapterSheet: View {
    @EnvironmentObject var store: AppStore
    let bookID: UUID
    let chapterID: UUID?
    @State private var title = ""
    @State private var targetText = ""

    var body: some View {
        SheetContainer(title: chapterID == nil ? "Add Chapter" : "Edit Chapter", subtitle: "Study & Plan",
                       saveTitle: chapterID == nil ? "Add Chapter" : "Save Chapter", tint: Theme.purple,
                       canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            var chapter = Chapter(title: title.trimmingCharacters(in: .whitespaces), targetHours: Double(targetText) ?? 0)
            if let chapterID,
               let existing = store.books.first(where: { $0.id == bookID })?.chapters.first(where: { $0.id == chapterID }) {
                chapter.id = chapterID
                chapter.isDone = existing.isDone
            }
            store.upsertChapter(chapter, in: bookID)
        }) {
            FormField(label: "Chapter title") { TextField("e.g. Vectors", text: $title).inputField() }
            FormField(label: "Target study hours for this chapter") { TextField("e.g. 6", text: $targetText).inputField() }
        }
        .frame(width: 480, height: 400)
        .onAppear {
            guard let chapterID,
                  let c = store.books.first(where: { $0.id == bookID })?.chapters.first(where: { $0.id == chapterID }) else { return }
            title = c.title
            targetText = c.targetHours == 0 ? "" : String(c.targetHours)
        }
    }
}

// MARK: - Growth tip

struct TipSheet: View {
    @EnvironmentObject var store: AppStore
    let id: UUID?
    @State private var category: TipCategory = .productivity
    @State private var title = ""
    @State private var bodyText = ""
    @State private var action = ""

    var body: some View {
        SheetContainer(title: id == nil ? "Record Personal Principle" : "Edit Principle", subtitle: "Growth Tips",
                       saveTitle: "Save", canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            var tip = GrowthTip(category: category, title: title, body: bodyText, action: action)
            if let id, let existing = store.tips.first(where: { $0.id == id }) {
                tip.id = id
                tip.bookmarked = existing.bookmarked
            }
            store.upsert(tip, \.tips)
        }) {
            FormField(label: "Category") {
                Picker("", selection: $category) { ForEach(TipCategory.allCases) { Text($0.rawValue).tag($0) } }
                    .labelsHidden().frame(maxWidth: .infinity)
            }
            FormField(label: "Title") { TextField("The principle in one line", text: $title).inputField() }
            FormField(label: "Insight") {
                TextField("Why it matters", text: $bodyText, axis: .vertical).lineLimit(2...5).inputField()
            }
            FormField(label: "Actionable next step") {
                TextField("What will you do next?", text: $action, axis: .vertical).lineLimit(2...4).inputField()
            }
        }
        .frame(width: 520, height: 560)
        .onAppear {
            guard let id, let t = store.tips.first(where: { $0.id == id }) else { return }
            category = t.category; title = t.title; bodyText = t.body; action = t.action
        }
    }
}

// MARK: - Daily routine entry

struct RoutineSheet: View {
    @EnvironmentObject var store: AppStore
    let id: UUID?
    @State private var date = Date()
    @State private var sleep = ""
    @State private var study = ""
    @State private var work = ""
    @State private var timeline = ""
    @State private var studyNotes = ""
    @State private var diet = ""
    @State private var insight = ""

    var body: some View {
        SheetContainer(title: id == nil ? "New Routine Entry" : "Edit Routine Entry", subtitle: "Daily Routine & Logs",
                       saveTitle: "Save Entry", onSave: {
            var entry = RoutineLog(date: date, sleep: Double(sleep) ?? 0, study: Double(study) ?? 0, work: Double(work) ?? 0,
                                   timeline: timeline, studyNotes: studyNotes, diet: diet, insight: insight)
            if let id { entry.id = id }
            store.upsert(entry, \.routines)
        }) {
            FormField(label: "Date") { DatePicker("", selection: $date, displayedComponents: .date).labelsHidden() }
            HStack(spacing: 14) {
                FormField(label: "Sleep (h)") { TextField("7.5", text: $sleep).inputField() }
                FormField(label: "Study (h)") { TextField("4", text: $study).inputField() }
                FormField(label: "Work (h)") { TextField("3", text: $work).inputField() }
            }
            FormField(label: "Timeline") {
                TextField("07:00 Meditation, 08:00 Coding, 17:00 Gym", text: $timeline, axis: .vertical).lineLimit(2...5).inputField()
            }
            FormField(label: "Study notes") { TextField("What did you study?", text: $studyNotes, axis: .vertical).lineLimit(1...4).inputField() }
            FormField(label: "Diet & health") { TextField("Meals, water, exercise", text: $diet, axis: .vertical).lineLimit(1...4).inputField() }
            FormField(label: "Daily insight") { TextField("One thing you learned today", text: $insight, axis: .vertical).lineLimit(1...4).inputField() }
        }
        .frame(width: 560, height: 700)
        .onAppear {
            guard let id, let r = store.routines.first(where: { $0.id == id }) else { return }
            date = r.date
            sleep = r.sleep == 0 ? "" : String(r.sleep)
            study = r.study == 0 ? "" : String(r.study)
            work = r.work == 0 ? "" : String(r.work)
            timeline = r.timeline; studyNotes = r.studyNotes; diet = r.diet; insight = r.insight
        }
    }
}

// MARK: - Study reminder

struct ReminderSheet: View {
    @EnvironmentObject var store: AppStore
    let id: UUID?
    @State private var title = "Time to study"
    @State private var time = Date()
    @State private var repeatsDaily = true
    @State private var sound: SoundChoice = .system("Glass")

    var body: some View {
        SheetContainer(title: id == nil ? "New Study Reminder" : "Edit Study Reminder", subtitle: "Notifications",
                       saveTitle: "Save Reminder", tint: Theme.purple,
                       canSave: !title.trimmingCharacters(in: .whitespaces).isEmpty, onSave: {
            let cal = Calendar.current
            var reminder = StudyReminder(title: title,
                                         hour: cal.component(.hour, from: time),
                                         minute: cal.component(.minute, from: time),
                                         repeatsDaily: repeatsDaily, sound: sound)
            if let id, let existing = store.reminders.first(where: { $0.id == id }) {
                reminder.id = id
                reminder.enabled = existing.enabled
            }
            store.upsert(reminder, \.reminders)
            SystemNotifier.requestAuthorization()
        }) {
            FormField(label: "Reminder title") { TextField("e.g. Physics revision", text: $title).inputField() }
            FormField(label: "Time") { DatePicker("", selection: $time, displayedComponents: .hourAndMinute).labelsHidden() }
            Toggle("Repeat every day", isOn: $repeatsDaily)
            FormField(label: "Sound") { SoundPickerView(choice: $sound) }
        }
        .frame(width: 500, height: 520)
        .onAppear {
            guard let id, let r = store.reminders.first(where: { $0.id == id }) else { return }
            title = r.title
            repeatsDaily = r.repeatsDaily
            sound = r.sound
            time = Calendar.current.date(bySettingHour: r.hour, minute: r.minute, second: 0, of: Date()) ?? Date()
        }
    }
}
