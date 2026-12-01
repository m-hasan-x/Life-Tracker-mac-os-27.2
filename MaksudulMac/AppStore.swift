import SwiftUI

/// Single in-memory source of truth. Swap the sample data for persistence (SwiftData / JSON / CloudKit) later.
final class AppStore: ObservableObject {
    // Shell
    @Published var activeSheet: ActiveSheet?
    @Published var displayName = "Hasan"
    @Published var userID = "@m-hasan"
    @Published var vaultHidden = true

    // Habits
    @Published var habits = Habit.samples
    @Published var stacks = [HabitStack(trigger: "Morning Espresso", action: "Review 10 Physics formula flashcards")]

    // Goals
    @Published var goals = Goal.samples

    // Notifications
    @Published var notifications = [
        AppNotification(kind: .habits, title: "Speaking Practice Reminder",
                        message: "Open MacBook Media Studio to practice your 5-minute English presentation.",
                        timestamp: "09:46 AM • 12/1/2026", unread: true),
        AppNotification(kind: .goals, title: "HSC Study Session Goal",
                        message: "Calculus Differentiation chapter session logged: keep up the momentum!",
                        timestamp: "08:16 AM • 12/1/2026", unread: true),
        AppNotification(kind: .tasks, title: "Daily Evening Reflection",
                        message: "Remember to complete your daily routine timeline before concluding the night.",
                        timestamp: "05:16 AM • 12/1/2026", unread: false),
    ]

    // Growth tips
    @Published var tips = GrowthTip.samples

    // Expenses
    @Published var transactions: [Transaction] = []
    @Published var accounts = ["Cash", "bKash", "Nagad", "Bank"]
    let usdRate = 122.0   // placeholder BDT → USD

    // Study
    @Published var books = Textbook.samples
    @Published var studyLogs = [
        StudyLog(title: "Higher Mathematics Paper 1 - Chapter 9",
                 note: "Mastered chain rule and tangent slopes for HSC board exams", hours: 2.0)
    ]
    @Published var todayStudyHours = 2.5
    let studyTargetHours = 4.5

    // Routine
    @Published var routines = [
        RoutineLog(date: "2026-12-01", sleep: 7.5, study: 4.5, work: 3.5,
                   timeline: "07:00 Meditation, 08:00 Code Architecture, 10:30 HSC Calculus, 17:00 Gym",
                   studyNotes: "Chapter 9: Differentiation CQ Problem Sets Completed",
                   diet: "Oats, Bananas, 3L Water, Grilled Chicken, Almonds",
                   insight: "Stateful React Hooks architecture and V8 engine execution")
    ]

    // Speaking
    @Published var practiceLogs: [PracticeLog] = []

    // MARK: Derived
    var unreadCount: Int { notifications.filter(\.unread).count }
    var completedHabits: Int { habits.filter(\.isDone).count }
    var longestStreak: Int { habits.map(\.streak).max() ?? 0 }
    var averageStreak: Double { habits.isEmpty ? 0 : Double(habits.map(\.streak).reduce(0, +)) / Double(habits.count) }
    var topHabit: Habit? { habits.max { $0.streak < $1.streak } }
    var totalIncome: Double { transactions.filter { $0.type == .income }.map(\.amount).reduce(0, +) }
    var totalExpense: Double { transactions.filter { $0.type == .expense }.map(\.amount).reduce(0, +) }
    var netBalance: Double { totalIncome - totalExpense }
    var chaptersDone: Int { books.map(\.doneCount).reduce(0, +) }
    var chaptersTotal: Int { books.map { $0.chapters.count }.reduce(0, +) }

    // MARK: Habits
    func toggle(_ habit: Habit) {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        habits[i].isDone.toggle()
        habits[i].streak = max(0, habits[i].streak + (habits[i].isDone ? 1 : -1))
    }
    func delete(_ habit: Habit) { habits.removeAll { $0.id == habit.id } }
    func addStack(trigger: String, action: String) {
        guard !trigger.isEmpty, !action.isEmpty else { return }
        stacks.append(HabitStack(trigger: trigger, action: action))
    }

    // MARK: Goals
    func bump(_ goal: Goal, by delta: Double) {
        guard let i = goals.firstIndex(where: { $0.id == goal.id }) else { return }
        goals[i].progress = min(1, goals[i].progress + delta)
    }
    func complete(_ goal: Goal) {
        guard let i = goals.firstIndex(where: { $0.id == goal.id }) else { return }
        goals[i].progress = 1
    }

    // MARK: Notifications
    func markAllRead() { for i in notifications.indices { notifications[i].unread = false } }
    func markRead(_ n: AppNotification) {
        if let i = notifications.firstIndex(where: { $0.id == n.id }) { notifications[i].unread = false }
    }

    // MARK: Expenses
    func transfer(from: String, to: String, amount: Double) {
        guard amount > 0, from != to else { return }
        transactions.insert(Transaction(date: .now, type: .expense, account: from, category: "Transfer out", amount: amount), at: 0)
        transactions.insert(Transaction(date: .now, type: .income, account: to, category: "Transfer in", amount: amount), at: 0)
    }

    // MARK: Study
    func toggle(chapter: Chapter, in book: Textbook) {
        guard let b = books.firstIndex(where: { $0.id == book.id }),
              let c = books[b].chapters.firstIndex(where: { $0.id == chapter.id }) else { return }
        books[b].chapters[c].isDone.toggle()
    }

    /// Logs a study session and auto-syncs it to today's routine entry.
    func logStudy(book: Textbook, chapter: Int, hours: Double, notes: String) {
        let title = "\(book.name) - Chapter \(chapter)"
        studyLogs.insert(StudyLog(title: title, note: notes.isEmpty ? "Study session logged" : notes, hours: hours), at: 0)
        todayStudyHours += hours
        if !routines.isEmpty {
            routines[0].study += hours
            routines[0].studyNotes += "; \(title)"
        }
    }
}
