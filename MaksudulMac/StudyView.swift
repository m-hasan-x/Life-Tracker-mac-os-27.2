import SwiftUI
import Combine

struct StudyView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedID: UUID?

    private var book: Textbook? { store.books.first { $0.id == selectedID } ?? store.books.first }

    var body: some View {
        VStack(spacing: 22) {
            stats
            HStack(alignment: .top, spacing: 24) {
                bookList.frame(width: 340)
                VStack(spacing: 22) {
                    StudyTimerCard(timer: store.timer)
                    chapterCard
                    StudyLogForm(book: book).id(book?.id)
                    RemindersCard()
                    recentLogs
                }
            }
        }
    }

    // MARK: Stats

    private var syllabusPercent: Int {
        store.chaptersTotal == 0 ? 0 : Int((Double(store.chaptersDone) / Double(store.chaptersTotal) * 100).rounded())
    }

    private var stats: some View {
        HStack(spacing: 20) {
            statCard(icon: "book", tint: Color(hex: 0x3B82F6), title: "SYLLABUS PROGRESS") {
                Text("\(syllabusPercent)%").font(.system(size: 32, weight: .bold, design: .monospaced))
                Text("\(store.chaptersDone) of \(store.chaptersTotal) Chapters Done")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            statCard(icon: "clock", tint: Theme.green, title: "TODAY'S STUDY HOURS") {
                Text(String(format: "%.1f / %.1fh", store.todayStudyHours, store.settings.dailyStudyTarget))
                    .font(.system(size: 26, weight: .bold, design: .monospaced))
                HStack(spacing: 6) {
                    Text(String(format: "%.1fh remaining", max(store.settings.dailyStudyTarget - store.todayStudyHours, 0)))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.green)
                    Stepper("", value: $store.settings.dailyStudyTarget, in: 0...16, step: 0.5).labelsHidden()
                }
            }
            statCard(icon: "flame", tint: Theme.orange, title: "ACTIVE BOOKS") {
                Text("\(store.books.count) Book\(store.books.count == 1 ? "" : "s")")
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                Text("Your custom syllabus").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            statCard(icon: "rosette", tint: Theme.purple, title: "AUTO-SYNC STATUS") {
                Label("Routine Sync Active", systemImage: "sparkles").font(.system(size: 18, weight: .bold))
                Text("Updates Daily Routine timeline").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
        }
    }

    private func statCard<C: View>(icon: String, tint: Color, title: String, @ViewBuilder content: () -> C) -> some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: icon).font(.system(size: 22)).foregroundStyle(tint)
                .frame(width: 56, height: 56)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 11, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
                content()
            }
            Spacer(minLength: 0)
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .leading)
        .card(radius: 22)
    }

    // MARK: Book list

    private var bookList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("MY TEXTBOOKS").font(.system(size: 14, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
                Spacer()
                Button { store.activeSheet = .book(nil) } label: { Label("Add Book", systemImage: "plus") }
                    .buttonStyle(FilledButtonStyle(tint: Theme.purple))
            }
            if store.books.isEmpty {
                EmptyState(icon: "books.vertical", title: "No books yet",
                           message: "Add a textbook, then add your own chapters and target hours.")
                    .card(radius: 18)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(store.books) { b in
                            let selected = b.id == book?.id
                            Button { selectedID = b.id } label: {
                                HStack(spacing: 14) {
                                    Capsule().fill(b.accent).frame(width: 6, height: 44)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(b.name).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                                            .multilineTextAlignment(.leading)
                                        Text(String(format: "%.1fh / %.1fh", store.studiedHours(book: b), b.targetHours))
                                            .font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("\(Int((b.progress * 100).rounded()))%")
                                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                                        Text("\(b.doneCount)/\(b.chapters.count) ch")
                                            .font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
                                    }
                                }
                                .padding(16)
                                .card(border: selected ? Theme.greenBorder : Theme.glassBorder, radius: 18, lineWidth: selected ? 2 : 1)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Edit Book") { store.activeSheet = .book(b.id) }
                                Button("Delete Book", role: .destructive) { store.deleteBook(b.id) }
                            }
                        }
                    }
                    .padding(2)
                }
                .frame(maxHeight: 620)
            }
        }
    }

    // MARK: Chapters

    @ViewBuilder private var chapterCard: some View {
        if let book {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            Text(book.name).font(.system(size: 22, weight: .bold))
                            Pill(text: String(format: "Target %.1fh", book.targetHours), fg: Theme.purple, bg: Theme.purpleSoft)
                        }
                        Text("Check off chapters as you finish revision & test papers")
                            .font(.system(size: 14)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(spacing: 10) {
                            Button { store.activeSheet = .book(book.id) } label: { Image(systemName: "pencil") }
                                .buttonStyle(.plain).foregroundStyle(Theme.muted)
                            Button { store.deleteBook(book.id) } label: { Image(systemName: "trash") }
                                .buttonStyle(.plain).foregroundStyle(Theme.muted)
                            Text("Book Completion").font(.system(size: 14, weight: .semibold))
                            Text("\(Int((book.progress * 100).rounded()))%")
                                .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.green)
                        }
                        ProgressBar(value: book.progress, tint: Theme.green, height: 8).frame(width: 260)
                    }
                }
                HStack {
                    Spacer()
                    Button { store.activeSheet = .chapter(bookID: book.id, chapterID: nil) } label: {
                        Label("Add Chapter", systemImage: "plus")
                    }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.purple))
                }
                Divider()
                if book.chapters.isEmpty {
                    Text("No chapters yet. Add your first chapter above.")
                        .font(.system(size: 14)).foregroundStyle(Theme.muted)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                        ForEach(Array(book.chapters.enumerated()), id: \.element.id) { index, ch in
                            chapterCell(book: book, index: index, ch: ch)
                        }
                    }
                }
            }
            .padding(24)
            .card(radius: 24)
        } else {
            EmptyState(icon: "book", title: "Add your first book",
                       message: "Books, chapters and study targets you create will show up here.",
                       actionTitle: "Add Book") { store.activeSheet = .book(nil) }
                .card(radius: 24)
        }
    }

    private func chapterCell(book: Textbook, index: Int, ch: Chapter) -> some View {
        HStack(spacing: 12) {
            Button { store.toggleChapter(ch.id, in: book.id) } label: {
                Image(systemName: "checkmark")
                    .opacity(ch.isDone ? 1 : 0)
                    .font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7).fill(ch.isDone ? Theme.green : Color.white.opacity(0.7)))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(ch.isDone ? Theme.green : Theme.line, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 3) {
                Text("Chapter \(index + 1): \(ch.title)")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                Text(String(format: "%.1fh / %.1fh", store.studiedHours(chapter: ch), ch.targetHours))
                    .font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 4)
            Button { store.activeSheet = .chapter(bookID: book.id, chapterID: ch.id) } label: { Image(systemName: "pencil") }
                .buttonStyle(.plain).foregroundStyle(Theme.muted)
            Button { store.deleteChapter(ch.id, in: book.id) } label: { Image(systemName: "trash") }
                .buttonStyle(.plain).foregroundStyle(Theme.muted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(ch.isDone ? Theme.greenSoft.opacity(0.9) : Color.white.opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(ch.isDone ? Theme.greenBorder : Theme.glassBorder, lineWidth: 1.5))
    }

    // MARK: Recent logs

    private var recentLogs: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Recent Study Logs (Auto-Synced)").font(.system(size: 18, weight: .bold))
            if store.studyLogs.isEmpty {
                Text("Sessions you log with the timer or the form appear here.")
                    .font(.system(size: 14)).foregroundStyle(Theme.muted)
            }
            ForEach(store.studyLogs.prefix(12)) { log in
                HStack(spacing: 14) {
                    Image(systemName: "doc.text").foregroundStyle(Theme.purple)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.purpleSoft))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(log.title).font(.system(size: 15, weight: .bold))
                        Text(log.note).font(.system(size: 14)).foregroundStyle(Theme.muted)
                        Text(log.date.stamp).font(.system(size: 11, design: .monospaced)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(String(format: "%.2fh", log.hours))
                        .font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(Theme.purple)
                    Button { store.remove(log.id, \.studyLogs) } label: { Image(systemName: "trash") }
                        .buttonStyle(.plain).foregroundStyle(Theme.muted)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.5)))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.glassBorder))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 24)
    }
}

// MARK: - Study timer card

struct StudyTimerCard: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject var timer: StudyTimer
    private let presets = [15, 25, 45, 60, 90]

    private var chapters: [Chapter] { store.books.first { $0.id == store.timerBookID }?.chapters ?? [] }

    private static func clock(_ s: Int) -> String {
        String(format: "%02d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("Study Timer", systemImage: "timer")
                    .font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.purple)
                Spacer()
                Picker("", selection: $timer.mode) {
                    ForEach(StudyTimer.Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 240)
                .disabled(timer.isRunning)
            }

            HStack(alignment: .center, spacing: 28) {
                Text(Self.clock(timer.displaySeconds))
                    .font(.system(size: 52, weight: .bold, design: .monospaced))
                    .foregroundStyle(timer.isRunning ? Theme.purple : Theme.ink)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Button { timer.isRunning ? timer.pause() : timer.start() } label: {
                            Label(timer.isRunning ? "Pause" : (timer.elapsed > 0 ? "Resume" : "Start"),
                                  systemImage: timer.isRunning ? "pause.fill" : "play.fill")
                        }
                        .buttonStyle(FilledButtonStyle(tint: Theme.purple))
                        Button { timer.reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                            .buttonStyle(OutlineButtonStyle(tint: Theme.muted))
                        Button { store.logTimerSession(finished: false) } label: {
                            Label("Log Session", systemImage: "checkmark.circle")
                        }
                        .buttonStyle(OutlineButtonStyle(tint: Theme.greenDark))
                        .disabled(timer.elapsed < 1)
                    }
                    if timer.mode == .countdown { ProgressBar(value: timer.progress, tint: Theme.purple, height: 8) }
                }
            }

            if timer.mode == .countdown {
                HStack(spacing: 10) {
                    Text("Duration").font(.system(size: 13, weight: .semibold))
                    TextField("", value: $timer.countdownMinutes, format: .number)
                        .frame(width: 56).inputField()
                    Text("min").font(.system(size: 13)).foregroundStyle(Theme.muted)
                    Stepper("", value: $timer.countdownMinutes, in: 1...600).labelsHidden()
                    ForEach(presets, id: \.self) { m in
                        FilterChip(title: "\(m)m", selected: timer.countdownMinutes == m, selectedFill: Theme.purple) {
                            timer.countdownMinutes = m
                        }
                    }
                }
                .disabled(timer.isRunning)
            }

            HStack(spacing: 14) {
                FormField(label: "Book") {
                    Picker("", selection: $store.timerBookID) {
                        Text("Free study").tag(UUID?.none)
                        ForEach(store.books) { Text($0.name).tag(UUID?.some($0.id)) }
                    }
                    .labelsHidden().frame(maxWidth: .infinity)
                }
                FormField(label: "Chapter") {
                    Picker("", selection: $store.timerChapterID) {
                        Text("Whole book").tag(UUID?.none)
                        ForEach(chapters) { Text($0.title).tag(UUID?.some($0.id)) }
                    }
                    .labelsHidden().frame(maxWidth: .infinity)
                }
            }
            .onChange(of: store.timerBookID) { store.timerChapterID = nil }

            Text("When a countdown finishes, the session is logged, a notification is added and your alert sound plays.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
        }
        .padding(24)
        .card(border: Theme.purple.opacity(0.25), radius: 24)
    }
}

// MARK: - Manual log form

struct StudyLogForm: View {
    @EnvironmentObject var store: AppStore
    let book: Textbook?

    @State private var chapterID: UUID?
    @State private var hours = "1.0"
    @State private var notes = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Log Study Session (Auto-Syncs to Daily Routine)", systemImage: "sparkles")
                    .font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.purple)
                Spacer()
            }
            HStack(alignment: .bottom, spacing: 16) {
                FormField(label: "Subject / Book") {
                    Text(book?.name ?? "Free study").font(.system(size: 14)).foregroundStyle(Theme.ink.opacity(0.8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.05)))
                }
                FormField(label: "Target Chapter") {
                    Picker("", selection: $chapterID) {
                        Text("Whole book").tag(UUID?.none)
                        ForEach(book?.chapters ?? []) { Text($0.title).tag(UUID?.some($0.id)) }
                    }
                    .labelsHidden().frame(maxWidth: .infinity)
                }
                FormField(label: "Study Duration (Hours) *") {
                    TextField("1.0", text: $hours).inputField()
                }
            }
            FormField(label: "Topics Covered / Reflection Notes") {
                TextField("e.g. Differentiation Tangent formulas, CQ problem sets 1-5", text: $notes).inputField()
            }
            HStack {
                Text("Submitting writes a verified entry to today's Daily Routine timeline.")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
                Spacer()
                Button {
                    store.logStudy(bookID: book?.id, chapterID: chapterID, hours: Double(hours) ?? 0, notes: notes)
                    notes = ""
                } label: { Label("Log & Auto-Sync Routine", systemImage: "plus") }
                .buttonStyle(FilledButtonStyle(tint: Theme.purple))
                .disabled((Double(hours) ?? 0) <= 0)
            }
        }
        .padding(24)
        .card(border: Theme.purple.opacity(0.18), radius: 24)
    }
}

// MARK: - Study reminders

struct RemindersCard: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Study Reminders", systemImage: "bell.badge")
                    .font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.purple)
                Spacer()
                Button { store.activeSheet = .reminder(nil) } label: { Label("New Reminder", systemImage: "plus") }
                    .buttonStyle(FilledButtonStyle(tint: Theme.purple))
            }
            if store.reminders.isEmpty {
                Text("Create a reminder with your own title, time and sound. It appears in Notifications when it fires.")
                    .font(.system(size: 14)).foregroundStyle(Theme.muted)
            }
            ForEach(store.reminders) { r in
                HStack(spacing: 14) {
                    Image(systemName: "alarm").foregroundStyle(Theme.purple)
                        .frame(width: 40, height: 40)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.purpleSoft))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.title).font(.system(size: 15, weight: .bold))
                        Text("\(r.timeString) • \(r.repeatsDaily ? "Daily" : "Once") • \(r.sound.displayName)")
                            .font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { r.enabled },
                        set: { value in
                            if let i = store.reminders.firstIndex(where: { $0.id == r.id }) { store.reminders[i].enabled = value }
                        })).labelsHidden()
                    Button { store.activeSheet = .reminder(r.id) } label: { Image(systemName: "pencil") }
                        .buttonStyle(.plain).foregroundStyle(Theme.muted)
                    Button { store.remove(r.id, \.reminders) } label: { Image(systemName: "trash") }
                        .buttonStyle(.plain).foregroundStyle(Theme.muted)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.5)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.glassBorder))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 24)
    }
}
