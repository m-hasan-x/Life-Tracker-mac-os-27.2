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

    var accent: Color {
        switch self {
        case .speaking, .study: Theme.purple
        default: Theme.green
        }
    }
}

/// Which modal is showing. `nil` ids mean "create new".
enum ActiveSheet: Identifiable, Hashable {
    case profile, reset, transaction
    case habit(UUID?)
    case goal(UUID?)
    case book(UUID?)
    case chapter(bookID: UUID, chapterID: UUID?)
    case tip(UUID?)
    case routine(UUID?)
    case reminder(UUID?)
    case attachment(Attachment)

    var id: String { String(describing: self) }
}

// MARK: - Date helpers

extension Date {
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private static let stampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "hh:mm a • M/d/yyyy"
        return f
    }()
    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    /// "2026-12-01" – used as a stable key for per-day data.
    var dayKey: String { Date.dayFormatter.string(from: self) }
    var stamp: String { Date.stampFormatter.string(from: self) }
    var clock24: String { Date.clockFormatter.string(from: self) }
}

// MARK: - User

struct UserProfile: Codable, Equatable {
    var name = ""
    var username = ""
    var salt = ""
    var passwordHash = ""
    var photoData: Data?
}

// MARK: - Attachments (photo / PDF copied into the app's folder, or a web link)

struct Attachment: Codable, Hashable {
    enum Kind: String, Codable { case image, pdf, link }
    var kind: Kind
    /// File name inside the Attachments folder, or the URL string for links.
    var value: String
    var displayName: String

    var icon: String {
        switch kind {
        case .image: "photo"
        case .pdf: "doc.richtext"
        case .link: "link"
        }
    }
}

// MARK: - Habits

struct Habit: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var timeRange: String
    /// Label shown on the attachment pill.
    var reference: String
    var frequency = "Daily"
    /// Day keys ("yyyy-MM-dd") on which the habit was checked off.
    var completedDays: [String] = []
    var attachment: Attachment?

    var isDoneToday: Bool { completedDays.contains(Date().dayKey) }

    var streak: Int {
        let cal = Calendar.current
        var day = Date()
        if !completedDays.contains(day.dayKey) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while completedDays.contains(day.dayKey), count < 5000 {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }
}

struct HabitStack: Identifiable, Hashable, Codable {
    var id = UUID()
    var trigger: String
    var action: String
}

// MARK: - Goals

enum GoalKind: String, CaseIterable, Identifiable, Codable {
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

struct Goal: Identifiable, Hashable, Codable {
    var id = UUID()
    var kind: GoalKind
    var category: String
    var title: String
    var detail: String
    var progress: Double
    var targetDate: Date
    var isCompleted: Bool { progress >= 1 }
}

// MARK: - Notifications

enum NotificationKind: String, Codable {
    case habits, goals, tasks, study

    var icon: String {
        switch self {
        case .habits: "sparkles"
        case .goals: "exclamationmark.circle"
        case .tasks: "checkmark.circle"
        case .study: "book"
        }
    }
    var tint: Color {
        switch self {
        case .habits: Theme.orange
        case .goals: Theme.muted
        case .tasks: Theme.green
        case .study: Theme.purple
        }
    }
}

struct AppNotification: Identifiable, Hashable, Codable {
    var id = UUID()
    var kind: NotificationKind
    var title: String
    var message: String
    var date: Date
    var unread: Bool
}

// MARK: - Sounds & reminders

enum SoundChoice: Codable, Hashable {
    case system(String)
    case custom(String)

    var displayName: String {
        switch self {
        case .system(let name), .custom(let name): name
        }
    }
}

struct StudyReminder: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var hour: Int
    var minute: Int
    var repeatsDaily = true
    var enabled = true
    var sound: SoundChoice = .system("Glass")
    var lastFiredKey: String?

    var timeString: String {
        let h12 = hour % 12 == 0 ? 12 : hour % 12
        return String(format: "%d:%02d %@", h12, minute, hour < 12 ? "AM" : "PM")
    }
}

/// Daily hour targets (Sleep / Study / Work).
struct DayTargets: Codable, Hashable {
    var sleep = 7.0
    var study = 4.0
    var work = 2.0
}

struct AppSettings: Codable {
    var soundEnabled = true
    var defaultSound: SoundChoice = .system("Glass")
    var customSounds: [String] = []
    var dailyStudyTarget: Double = 2
    var languages: [String] = ["English (US)"]
    /// Optional so files saved by older versions still decode.
    var defaultTargets: DayTargets?

    var dayTargets: DayTargets {
        get { defaultTargets ?? DayTargets() }
        set { defaultTargets = newValue }
    }
}

// MARK: - Growth tips

enum TipCategory: String, CaseIterable, Identifiable, Codable {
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

struct GrowthTip: Identifiable, Hashable, Codable {
    var id = UUID()
    var category: TipCategory
    var title: String
    var body: String
    var action: String
    var bookmarked = false
}

// MARK: - Expenses

enum TxType: String, CaseIterable, Identifiable, Codable {
    case income = "Income", expense = "Expense"
    var id: String { rawValue }
}

struct Transaction: Identifiable, Hashable, Codable {
    var id = UUID()
    var date: Date
    var type: TxType
    var account: String
    var category: String
    var amount: Double
    /// Optional transaction slip / receipt (image or PDF).
    var slip: Attachment?
}

// MARK: - Study

struct Chapter: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var targetHours: Double = 0
    var isDone = false
}

struct Textbook: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var colorIndex: Int = 0
    var targetHours: Double = 0
    var chapters: [Chapter] = []

    static let palette: [Color] = [
        Color(hex: 0x4F63E8), Color(hex: 0x8B5CF6), Color(hex: 0x34A07A), Color(hex: 0x2BAA9A),
        Color(hex: 0xE8832A), Color(hex: 0xE0476B), Color(hex: 0x3C9A52), Color(hex: 0x3B8FD1),
    ]

    var accent: Color { Textbook.palette[abs(colorIndex) % Textbook.palette.count] }
    var doneCount: Int { chapters.filter(\.isDone).count }
    var progress: Double { chapters.isEmpty ? 0 : Double(doneCount) / Double(chapters.count) }
}

struct StudyLog: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var note: String
    var hours: Double
    var date: Date
    var bookID: UUID?
    var chapterID: UUID?
}

// MARK: - Routine (with Target vs. Actual)

struct RoutineTask: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var isDone = false
}

struct TargetComparison: Identifiable {
    var name: String
    var icon: String
    var target: Double
    var actual: Double

    var id: String { name }
    var met: Bool { actual >= target }
    var difference: Double { actual - target }
    var ratio: Double { target > 0 ? actual / target : 0 }

    /// "Goal Met" / "Goal Met (+1.0h)" / "−1.0h shortfall"
    var summary: String {
        if met { return difference > 0.049 ? String(format: "Goal Met (+%.1fh)", difference) : "Goal Met" }
        return String(format: "−%.1fh shortfall", -difference)
    }

    /// "Target: 7.0h | Actual: 6.0h"
    var detail: String { String(format: "Target: %.1fh | Actual: %.1fh", target, actual) }
}

struct RoutineLog: Identifiable, Hashable, Codable {
    var id = UUID()
    var date: Date
    var sleep: Double = 0
    var study: Double = 0
    var work: Double = 0
    var timeline = ""
    var studyNotes = ""
    var diet = ""
    var insight = ""
    /// Optional so entries saved by older versions still decode.
    var targets: DayTargets?
    var tasks: [RoutineTask]?

    var customTasks: [RoutineTask] { tasks ?? [] }

    var comparisons: [TargetComparison] {
        guard let t = targets else { return [] }
        var rows: [TargetComparison] = []
        if t.sleep > 0 { rows.append(TargetComparison(name: "Sleep", icon: "moon.zzz", target: t.sleep, actual: sleep)) }
        if t.study > 0 { rows.append(TargetComparison(name: "Study", icon: "book", target: t.study, actual: study)) }
        if t.work > 0 { rows.append(TargetComparison(name: "Work", icon: "briefcase", target: t.work, actual: work)) }
        return rows
    }
}

struct PracticeLog: Identifiable, Hashable, Codable {
    var id = UUID()
    var language: String
    var mode: String
    var seconds: Int
    var date: Date
}

// MARK: - Everything that is saved to disk

struct AppData: Codable {
    var profile: UserProfile?
    var habits: [Habit] = []
    var stacks: [HabitStack] = []
    var goals: [Goal] = []
    var notifications: [AppNotification] = []
    var tips: [GrowthTip] = []
    var transactions: [Transaction] = []
    var books: [Textbook] = []
    var studyLogs: [StudyLog] = []
    var routines: [RoutineLog] = []
    var practiceLogs: [PracticeLog] = []
    var reminders: [StudyReminder] = []
    var settings = AppSettings()

    init() {}

    // Tolerant decoding: files saved by older versions still load after you add new fields.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        profile = try c.decodeIfPresent(UserProfile.self, forKey: .profile)
        habits = try c.decodeIfPresent([Habit].self, forKey: .habits) ?? []
        stacks = try c.decodeIfPresent([HabitStack].self, forKey: .stacks) ?? []
        goals = try c.decodeIfPresent([Goal].self, forKey: .goals) ?? []
        notifications = try c.decodeIfPresent([AppNotification].self, forKey: .notifications) ?? []
        tips = try c.decodeIfPresent([GrowthTip].self, forKey: .tips) ?? []
        transactions = try c.decodeIfPresent([Transaction].self, forKey: .transactions) ?? []
        books = try c.decodeIfPresent([Textbook].self, forKey: .books) ?? []
        studyLogs = try c.decodeIfPresent([StudyLog].self, forKey: .studyLogs) ?? []
        routines = try c.decodeIfPresent([RoutineLog].self, forKey: .routines) ?? []
        practiceLogs = try c.decodeIfPresent([PracticeLog].self, forKey: .practiceLogs) ?? []
        reminders = try c.decodeIfPresent([StudyReminder].self, forKey: .reminders) ?? []
        settings = try c.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
    }
}
