import SwiftUI

struct StudyView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedID: UUID?

    private var book: Textbook {
        store.books.first { $0.id == selectedID } ?? store.books[0]
    }

    var body: some View {
        VStack(spacing: 22) {
            stats
            HStack(alignment: .top, spacing: 24) {
                bookList.frame(width: 340)
                VStack(spacing: 22) {
                    chapterCard
                    StudyLogForm(book: book).id(book.id)
                    recentLogs
                }
            }
        }
    }

    // MARK: Stats

    private var stats: some View {
        HStack(spacing: 20) {
            statCard(icon: "book", tint: Color(hex: 0x3B82F6), title: "HSC SYLLABUS PROGRESS") {
                Text("\(Int((Double(store.chaptersDone) / Double(max(store.chaptersTotal, 1))) * 100))%")
                    .font(.system(size: 32, weight: .bold, design: .monospaced))
                Text("\(store.chaptersDone) of \(store.chaptersTotal) Chapters Done")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            statCard(icon: "clock", tint: Theme.green, title: "TODAY'S STUDY HOURS") {
                Text(String(format: "%.1f / %.1fh", store.todayStudyHours, store.studyTargetHours))
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                Text(String(format: "%.1fh remaining", max(store.studyTargetHours - store.todayStudyHours, 0)))
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.green)
            }
            statCard(icon: "flame", tint: Theme.orange, title: "ACTIVE SCIENCE BOOKS") {
                Text("\(store.books.count) Books").font(.system(size: 28, weight: .bold, design: .monospaced))
                Text("NCTB Board Syllabus").font(.system(size: 13)).foregroundStyle(Theme.muted)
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
                Text("NCTB SCIENCE TEXTBOOKS").font(.system(size: 14, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
                Spacer()
                Text("Select to track").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(store.books) { b in
                        let selected = b.id == book.id
                        Button { selectedID = b.id } label: {
                            HStack(spacing: 14) {
                                Capsule().fill(b.accent).frame(width: 6, height: 44)
                                Text(b.name).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(Int((b.progress * 100).rounded()))%")
                                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    Text("\(b.doneCount)/\(b.chapters.count) ch")
                                        .font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
                                }
                            }
                            .padding(16)
                            .card(border: selected ? Theme.greenBorder : Theme.line, radius: 18, lineWidth: selected ? 2 : 1)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
            }
            .frame(height: 620)
        }
    }

    // MARK: Chapters

    private var chapterCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Text(book.name).font(.system(size: 22, weight: .bold))
                        Pill(text: book.name, fg: Theme.muted, bg: Theme.faint)
                    }
                    Text("Check off chapters as you finish revision & test papers")
                        .font(.system(size: 14)).foregroundStyle(Theme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 14) {
                        Text("Book Completion").font(.system(size: 14, weight: .semibold))
                        Text("\(Int((book.progress * 100).rounded()))%")
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.green)
                    }
                    ProgressBar(value: book.progress, tint: Theme.green, height: 8).frame(width: 330)
                }
            }
            Divider()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                ForEach(book.chapters) { ch in
                    Button { store.toggle(chapter: ch, in: book) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "checkmark")
                                .opacity(ch.isDone ? 1 : 0)
                                .font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(RoundedRectangle(cornerRadius: 7).fill(ch.isDone ? Theme.green : Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(ch.isDone ? Theme.green : Theme.line, lineWidth: 1.5))
                            Text("Chapter \(ch.number): \(ch.title)")
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 4)
                            Text("Ch \(ch.number)").font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.muted)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(ch.isDone ? Theme.greenSoft : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(ch.isDone ? Theme.greenBorder : Theme.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(24)
        .card(radius: 24)
    }

    // MARK: Recent logs

    private var recentLogs: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Recent Study Logs (Auto-Synced)").font(.system(size: 18, weight: .bold))
            ForEach(store.studyLogs) { log in
                HStack(spacing: 14) {
                    Image(systemName: "doc.text").foregroundStyle(Theme.purple)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.purpleSoft))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(log.title).font(.system(size: 15, weight: .bold))
                        Text(log.note).font(.system(size: 14)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(String(format: "%.1fh", log.hours))
                        .font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(Theme.purple)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.canvas))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 24)
    }
}

struct StudyLogForm: View {
    @EnvironmentObject var store: AppStore
    let book: Textbook

    @State private var chapter = 1
    @State private var hours = "2.0"
    @State private var notes = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Log Study Session (Auto-Syncs to Daily Routine)", systemImage: "sparkles")
                    .font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.purple)
                Spacer()
                Text("One-click Sync").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.purple)
            }
            HStack(alignment: .bottom, spacing: 16) {
                FormField(label: "Subject / Book") {
                    Text(book.name).font(.system(size: 14)).foregroundStyle(Theme.ink.opacity(0.8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.faint))
                }
                FormField(label: "Target Chapter") {
                    Picker("", selection: $chapter) {
                        ForEach(book.chapters) { Text("Ch \($0.number): \($0.title)").tag($0.number) }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }
                FormField(label: "Study Duration (Hours) *") {
                    TextField("2.0", text: $hours).inputField()
                }
            }
            FormField(label: "Topics Covered / Reflection Notes") {
                TextField("e.g. Differentiation Tangent formulas, CQ problem sets 1-5", text: $notes).inputField()
            }
            HStack(alignment: .center) {
                Text("Submitting automatically writes a verified routine entry to today's Daily Log timeline.")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
                Spacer()
                Button {
                    store.logStudy(book: book, chapter: chapter, hours: Double(hours) ?? 0, notes: notes)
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
