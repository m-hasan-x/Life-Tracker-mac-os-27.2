import SwiftUI

// MARK: - Navigation

enum Workspace: String, CaseIterable, Identifiable {
    case habits        = "Habit Tracker"
    case goals         = "Goals System"
    case analytics     = "History & Analytics"
    case speaking      = "Speaking Practice"
    case growth        = "Growth Tips"
    case notifications = "Notifications"
    case expenses      = "Expense Tracker"
    case study         = "Study & Plan"
    case routine       = "Daily Routine & Logs"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .habits: "checkmark.circle"
        case .goals: "scope"
        case .analytics: "chart.bar"
        case .speaking: "film"
        case .growth: "lightbulb"
        case .notifications: "bell"
        case .expenses: "dollarsign.square"
        case .study: "book"
        case .routine: "calendar"
        }
    }

    /// Selected-row color (purple for Speaking and Study, green elsewhere – as in the web app).
    var accent: Color {
        switch self {
        case .speaking, .study: Theme.purple
        default: Theme.green
        }
    }
}

enum ActiveSheet: String, Identifiable {
    case passport, profile, newHabit, reset, newGoal, transaction, transfer
    var id: String { rawValue }
}

// MARK: - Habits

struct Habit: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var timeRange: String
    var reference: String
    var streak: Int
    var isDone = true
    var frequency = "Daily"

    static let samples: [Habit] = [
        Habit(title: "Daily Book Reading (30 Mins)", timeRange: "07:30 AM - 08:00 AM", reference: "Atomic Habits Notes", streak: 5),
        Habit(title: "Physical Workout & Exercise (45 Mins)", timeRange: "05:00 PM - 05:45 PM", reference: "Strength Routine", streak: 4),
        Habit(title: "Learning a New Skill (Web Architecture & TypeScript)", timeRange: "08:30 PM - 09:30 PM", reference: "System Documentation", streak: 6),
        Habit(title: "Speaking Practice & Presentation Rehearsal", timeRange: "09:45 PM - 10:15 PM", reference: "Vocal Modulation", streak: 3),
        Habit(title: "Productivity Deep Work Session (2 Hours)", timeRange: "09:00 AM - 11:00 AM", reference: "Deep Work Flow", streak: 7),
        Habit(title: "Daily Reflection & Evening Journaling", timeRange: "10:30 PM - 10:50 PM", reference: "Day In Review", streak: 8),
    ]
}

struct HabitStack: Identifiable, Hashable {
    let id = UUID()
    var trigger: String
    var action: String
}

// MARK: - Goals

enum GoalKind: String, CaseIterable, Identifiable {
    case daily = "Daily", weekly = "Weekly", longTerm = "Long-Term"
    var id: String { rawValue }
    var tagColors: (fg: Color, bg: Color) {
        switch self {
        case .daily: (Theme.orange, Theme.orangeSoft)
        case .weekly: (Theme.purple, Theme.purpleSoft)
        case .longTerm: (Theme.orange, Theme.orangeSoft)
        }
    }
}

struct Goal: Identifiable, Hashable {
    let id = UUID()
    var kind: GoalKind
    var category: String
    var title: String
    var detail: String
    var progress: Double
    var target: String
    var isCompleted: Bool { progress >= 1 }

    static let samples: [Goal] = [
        Goal(kind: .daily, category: "Academic",
             title: "Master HSC Physics Dynamics & Calculus Problem Sets",
             detail: "Complete 50 Board Creative Questions and achieve 100% conceptual mastery.",
             progress: 0.65, target: "2026-12-03"),
        Goal(kind: .weekly, category: "Communication",
             title: "Record 3 Camera Speaking Practice Rehearsals",
             detail: "Conduct video speech recordings in Media Studio to refine vocal clarity and pacing.",
             progress: 0.40, target: "2026-12-08"),
        Goal(kind: .longTerm, category: "Milestone",
             title: "Secure Golden A+ (GPA 5.0) in HSC Board Examination",
             detail: "Consistent top-tier academic score across Physics, Chemistry, and Higher Mathematics.",
             progress: 0.55, target: "2027-04-01"),
    ]
}

// MARK: - Notifications

enum NotificationKind { case habits, goals, tasks
    var icon: String {
        switch self {
        case .habits: "sparkles"
        case .goals: "exclamationmark.circle"
        case .tasks: "checkmark.circle"
        }
    }
    var tint: Color { self == .habits ? Theme.orange : Theme.green }
}

struct AppNotification: Identifiable, Hashable {
    let id = UUID()
    var kind: NotificationKind
    var title: String
    var message: String
    var timestamp: String
    var unread: Bool
}

// MARK: - Growth tips

enum TipCategory: String, CaseIterable, Identifiable {
    case speaking = "Public Speaking", productivity = "Productivity", mindset = "Mindset", wellness = "Wellness"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .speaking: "mic"
        case .productivity: "bolt"
        case .mindset: "brain.head.profile"
        case .wellness: "heart"
        }
    }
    var badge: String {
        switch self {
        case .speaking: "SPEAKING & SPEECH"
        case .productivity: "PRODUCTIVITY"
        case .mindset: "MINDSET"
        case .wellness: "WELLNESS"
        }
    }
    var tint: Color {
        switch self {
        case .speaking: Theme.purple
        case .productivity: Theme.orange
        case .mindset: Color(hex: 0x2563EB)
        case .wellness: Color(hex: 0xDB2777)
        }
    }
}

struct GrowthTip: Identifiable, Hashable {
    let id = UUID()
    var category: TipCategory
    var title: String
    var body: String
    var action: String
    var bookmarked = false

    static let samples: [GrowthTip] = [
        GrowthTip(category: .speaking, title: "The 2-Second Strategic Pause in Public Speaking",
                  body: "When you feel the urge to say \"um\", \"ah\", or \"like\", replace the filler word with complete silence for 2 seconds.",
                  action: "During your next MacBook video rehearsal, pause and breathe for 2 full seconds before answering or switching slides."),
        GrowthTip(category: .speaking, title: "Camera Eye Contact: The Lens is Your Audience",
                  body: "Looking at your screen image breaks eye contact with viewers. Staring directly into the MacBook camera lens creates intimate connection.",
                  action: "Stick a small yellow dot right beside your webcam lens. Look at the dot whenever delivering your core takeaway."),
        // Placeholder tips so the "8 actionable principles" counter matches the web app.
        GrowthTip(category: .productivity, title: "Two-Minute Rule for Small Tasks",
                  body: "If a task takes less than two minutes, do it immediately instead of scheduling it.",
                  action: "Clear every sub-two-minute item from your inbox before starting deep work."),
        GrowthTip(category: .productivity, title: "Time-Box Deep Work Blocks",
                  body: "Protect a fixed 2-hour window with notifications off and one clear deliverable.",
                  action: "Tomorrow, set a 2-hour timer and write the single outcome on a sticky note first."),
        GrowthTip(category: .mindset, title: "Review Wins Before Gaps",
                  body: "Start your evening reflection by naming three wins, then pick one improvement.",
                  action: "In tonight's journaling, list three wins before anything else."),
        GrowthTip(category: .mindset, title: "Identity-Based Habits",
                  body: "Frame habits as who you are becoming, not just what you want to achieve.",
                  action: "Rewrite one habit title as \"I am someone who …\"."),
        GrowthTip(category: .wellness, title: "20-20-20 Eye Break",
                  body: "Every 20 minutes, look at something 20 feet away for 20 seconds to reduce eye strain.",
                  action: "Set a repeating 20-minute timer during your next study session."),
        GrowthTip(category: .wellness, title: "Hydrate Before Caffeine",
                  body: "Drink a full glass of water within 15 minutes of waking, before your first coffee.",
                  action: "Place a filled water bottle beside your bed tonight."),
    ]
}

// MARK: - Expenses

enum TxType: String, CaseIterable, Identifiable {
    case income = "Income", expense = "Expense"
    var id: String { rawValue }
}

struct Transaction: Identifiable, Hashable {
    let id = UUID()
    var date: Date
    var type: TxType
    var account: String
    var category: String
    var amount: Double
}

// MARK: - Study

struct Chapter: Identifiable, Hashable {
    let id = UUID()
    var number: Int
    var title: String
    var isDone: Bool
}

struct Textbook: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var accent: Color
    var chapters: [Chapter]

    var doneCount: Int { chapters.filter(\.isDone).count }
    var progress: Double { chapters.isEmpty ? 0 : Double(doneCount) / Double(chapters.count) }

    static func make(_ name: String, _ accent: Color, total: Int, done: Int, titles: [String] = []) -> Textbook {
        let chapters = (1...total).map { i in
            Chapter(number: i, title: i <= titles.count ? titles[i - 1] : "Topic Set \(i)", isDone: i <= done)
        }
        return Textbook(name: name, accent: accent, chapters: chapters)
    }

    static let samples: [Textbook] = [
        make("Physics 1st Paper", Color(hex: 0x4F63E8), total: 10, done: 3, titles: [
            "Physical World & Measurement", "Vectors", "Dynamics", "Newtonian Mechanics",
            "Work, Energy & Power", "Gravitation", "Structural Properties of Matter",
            "Periodic Motion", "Waves", "Ideal Gas & Kinetic Theory"]),
        make("Physics 2nd Paper", Color(hex: 0x8B5CF6), total: 11, done: 2),
        make("Chemistry 1st Paper", Color(hex: 0x34A07A), total: 5, done: 2),
        make("Chemistry 2nd Paper", Color(hex: 0x2BAA9A), total: 5, done: 1),
        make("Higher Mathematics 1st Paper", Color(hex: 0xE8832A), total: 10, done: 4),
        make("Higher Mathematics 2nd Paper", Color(hex: 0xE0476B), total: 10, done: 2),
        make("Botany (Biology 1st Paper)", Color(hex: 0x3C9A52), total: 12, done: 2),
        make("Information & Communication Technology", Color(hex: 0x3B8FD1), total: 6, done: 2),
    ]
}

struct StudyLog: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var note: String
    var hours: Double
}

// MARK: - Routine / Practice

struct RoutineLog: Identifiable, Hashable {
    let id = UUID()
    var date: String
    var sleep: Double
    var study: Double
    var work: Double
    var timeline: String
    var studyNotes: String
    var diet: String
    var insight: String
}

struct PracticeLog: Identifiable, Hashable {
    let id = UUID()
    var language: String
    var mode: String
    var seconds: Int
    var date: Date
}
