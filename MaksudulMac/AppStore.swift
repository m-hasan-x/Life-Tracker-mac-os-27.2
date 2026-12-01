import SwiftUI
import Combine
import AppKit
import CryptoKit
import UserNotifications
import UniformTypeIdentifiers

// MARK: - Disk persistence (JSON in Application Support)

enum Persistence {
    static var supportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("MaksudulProductivity", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var fileURL: URL { supportDirectory.appendingPathComponent("data.json") }

    static func load() -> AppData {
        guard let data = try? Data(contentsOf: fileURL) else { return AppData() }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(AppData.self, from: data)
        } catch {
            // Keep the unreadable file around instead of silently overwriting it.
            let backup = supportDirectory.appendingPathComponent("data-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: fileURL, to: backup)
            return AppData()
        }
    }

    static func save(_ appData: AppData) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(appData) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - Image picking (profile photo)

enum ImagePicker {
    static func pickProfileImageData() -> Data? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Choose a profile picture"
        guard panel.runModal() == .OK, let url = panel.url, let image = NSImage(contentsOf: url) else { return nil }
        return downscaledPNG(image, maxSide: 512)
    }

    static func downscaledPNG(_ image: NSImage, maxSide: CGFloat) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1, maxSide / max(size.width, size.height))
        let newSize = NSSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                                         pixelsWide: Int(newSize.width), pixelsHigh: Int(newSize.height),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = newSize
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: newSize), from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}

// MARK: - Sounds

enum SoundManager {
    static let systemSounds = ["Basso", "Blow", "Bottle", "Frog", "Funk", "Glass", "Hero",
                               "Morse", "Ping", "Pop", "Purr", "Sosumi", "Submarine", "Tink"]
    static var current: NSSound?

    static var soundsDirectory: URL {
        let dir = Persistence.supportDirectory.appendingPathComponent("Sounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func play(_ choice: SoundChoice) {
        current?.stop()
        switch choice {
        case .system(let name):
            current = NSSound(named: NSSound.Name(name))
        case .custom(let file):
            current = NSSound(contentsOf: soundsDirectory.appendingPathComponent(file), byReference: true)
        }
        current?.play()
    }

    /// Lets the user pick an audio file; it is copied into the app's Sounds folder and its file name returned.
    static func importSound() -> String? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Choose a notification sound"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        let destination = soundsDirectory.appendingPathComponent(url.lastPathComponent)
        try? FileManager.default.removeItem(at: destination)
        do { try FileManager.default.copyItem(at: url, to: destination) } catch { return nil }
        return url.lastPathComponent
    }
}

/// Optional macOS notification-center banners (shown when the app is in the background).
enum SystemNotifier {
    static func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    static func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Study timer (lives in the store so it keeps running when you change tabs)

final class StudyTimer: ObservableObject {
    enum Mode: String, CaseIterable, Identifiable {
        case stopwatch = "Stopwatch", countdown = "Countdown"
        var id: String { rawValue }
    }

    @Published var mode: Mode = .countdown
    @Published var countdownMinutes = 25
    @Published var elapsed = 0
    @Published var isRunning = false

    var onFinish: (() -> Void)?
    private var cancellable: AnyCancellable?

    var remaining: Int { max(countdownMinutes * 60 - elapsed, 0) }
    var displaySeconds: Int { mode == .countdown ? remaining : elapsed }
    var progress: Double {
        mode == .countdown && countdownMinutes > 0 ? Double(elapsed) / Double(countdownMinutes * 60) : 0
    }

    func start() {
        guard !isRunning else { return }
        if mode == .countdown && remaining == 0 { elapsed = 0 }
        isRunning = true
        cancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    func pause() {
        isRunning = false
        cancellable?.cancel()
        cancellable = nil
    }

    func reset() {
        pause()
        elapsed = 0
    }

    private func tick() {
        elapsed += 1
        if mode == .countdown && elapsed >= countdownMinutes * 60 {
            pause()
            onFinish?()
        }
    }
}

// MARK: - Store

final class AppStore: ObservableObject {
    // Session / shell
    @Published var profile: UserProfile?
    @Published var isUnlocked = false
    @Published var activeSheet: ActiveSheet?

    // Saved data
    @Published var habits: [Habit] = []
    @Published var stacks: [HabitStack] = []
    @Published var goals: [Goal] = []
    @Published var notifications: [AppNotification] = []
    @Published var tips: [GrowthTip] = []
    @Published var transactions: [Transaction] = []
    @Published var books: [Textbook] = []
    @Published var studyLogs: [StudyLog] = []
    @Published var routines: [RoutineLog] = []
    @Published var practiceLogs: [PracticeLog] = []
    @Published var reminders: [StudyReminder] = []
    @Published var settings = AppSettings()

    // Not saved: what the running timer is attached to
    @Published var timerBookID: UUID?
    @Published var timerChapterID: UUID?
    let timer = StudyTimer()

    let usdRate = 122.0   // placeholder BDT → USD
    private var cancellables = Set<AnyCancellable>()

    init() {
        let data = Persistence.load()
        profile = data.profile
        habits = data.habits
        stacks = data.stacks
        goals = data.goals
        notifications = data.notifications
        tips = data.tips
        transactions = data.transactions
        books = data.books
        studyLogs = data.studyLogs
        routines = data.routines
        practiceLogs = data.practiceLogs
        reminders = data.reminders
        settings = data.settings

        // Auto-save shortly after any change, and once more on quit.
        objectWillChange
            .debounce(for: .seconds(0.6), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.save() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)
            .sink { [weak self] _ in self?.save() }
            .store(in: &cancellables)

        // Reminder heartbeat
        Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.checkReminders() }
            .store(in: &cancellables)

        timer.onFinish = { [weak self] in self?.logTimerSession(finished: true) }
    }

    func save() {
        var data = AppData()
        data.profile = profile
        data.habits = habits
        data.stacks = stacks
        data.goals = goals
        data.notifications = notifications
        data.tips = tips
        data.transactions = transactions
        data.books = books
        data.studyLogs = studyLogs
        data.routines = routines
        data.practiceLogs = practiceLogs
        data.reminders = reminders
        data.settings = settings
        Persistence.save(data)
    }

    // MARK: Authentication

    var displayName: String { profile?.name ?? "" }

    static func hash(_ password: String, salt: String) -> String {
        SHA256.hash(data: Data((salt + password).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func signUp(name: String, username: String, password: String, photo: Data?) {
        let salt = UUID().uuidString
        profile = UserProfile(name: name, username: username, salt: salt,
                              passwordHash: Self.hash(password, salt: salt), photoData: photo)
        isUnlocked = true
        save()
    }

    func signIn(password: String) -> Bool {
        guard let profile else { return false }
        let ok = Self.hash(password, salt: profile.salt) == profile.passwordHash
        if ok { isUnlocked = true }
        return ok
    }

    /// Locks the app; saved data stays on disk.
    func signOut() {
        activeSheet = nil
        isUnlocked = false
        save()
    }

    func updateProfile(name: String, username: String, photo: Data?) {
        profile?.name = name
        profile?.username = username
        profile?.photoData = photo
    }

    // MARK: Password recovery

    private static func normalizedIdentity(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// False when the account was created without a username/email, so there is nothing to verify against.
    var canRecoverPassword: Bool {
        guard let profile else { return false }
        return !Self.normalizedIdentity(profile.username).isEmpty
    }

    /// Case-insensitive, trimmed comparison against the saved username / email.
    func verifyIdentity(_ entered: String) -> Bool {
        guard let profile else { return false }
        let saved = Self.normalizedIdentity(profile.username)
        return !saved.isEmpty && saved == Self.normalizedIdentity(entered)
    }

    /// Saves a new password using a fresh salt and the same hashing as sign-up, then persists to disk.
    /// The app stays locked so the user signs in with the new password.
    @discardableResult
    func resetPassword(newPassword: String) -> Bool {
        guard let current = profile, !newPassword.isEmpty else { return false }
        let salt = UUID().uuidString
        profile = UserProfile(name: current.name, username: current.username, salt: salt,
                              passwordHash: Self.hash(newPassword, salt: salt), photoData: current.photoData)
        save()
        return true
    }

    // MARK: Generic list helpers

    func upsert<T: Identifiable>(_ item: T, _ keyPath: ReferenceWritableKeyPath<AppStore, [T]>) where T.ID == UUID {
        if let i = self[keyPath: keyPath].firstIndex(where: { $0.id == item.id }) {
            self[keyPath: keyPath][i] = item
        } else {
            self[keyPath: keyPath].append(item)
        }
    }

    func remove<T: Identifiable>(_ id: UUID, _ keyPath: ReferenceWritableKeyPath<AppStore, [T]>) where T.ID == UUID {
        self[keyPath: keyPath].removeAll { $0.id == id }
    }

    // MARK: Notifications

    var unreadCount: Int { notifications.filter(\.unread).count }

    func notify(_ kind: NotificationKind, title: String, message: String,
                sound: SoundChoice? = nil, playSound: Bool = true) {
        notifications.insert(AppNotification(kind: kind, title: title, message: message, date: .now, unread: true), at: 0)
        if playSound && settings.soundEnabled { SoundManager.play(sound ?? settings.defaultSound) }
    }

    func markAllRead() { for i in notifications.indices { notifications[i].unread = false } }

    func markRead(_ n: AppNotification) {
        if let i = notifications.firstIndex(where: { $0.id == n.id }) { notifications[i].unread = false }
    }

    // MARK: Habits

    func toggle(_ habit: Habit) {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        let key = Date().dayKey
        if habits[i].completedDays.contains(key) {
            habits[i].completedDays.removeAll { $0 == key }
        } else {
            habits[i].completedDays.append(key)
        }
    }

    func addStack(trigger: String, action: String) {
        guard !trigger.isEmpty, !action.isEmpty else { return }
        stacks.append(HabitStack(trigger: trigger, action: action))
    }

    var completedToday: Int { habits.filter(\.isDoneToday).count }
    var longestStreak: Int { habits.map(\.streak).max() ?? 0 }
    var averageStreak: Double {
        habits.isEmpty ? 0 : Double(habits.map(\.streak).reduce(0, +)) / Double(habits.count)
    }
    var topHabit: Habit? { habits.max { $0.streak < $1.streak } }

    func lastDays(_ n: Int) -> [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        return (0..<n).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }

    func checkIns(on date: Date) -> Int {
        let key = date.dayKey
        return habits.filter { $0.completedDays.contains(key) }.count
    }

    func totalCheckIns(days: Int?) -> Int {
        if let days { return lastDays(days).map { checkIns(on: $0) }.reduce(0, +) }
        return habits.map { $0.completedDays.count }.reduce(0, +)
    }

    // MARK: Goals

    func bump(_ goal: Goal, by delta: Double) {
        guard let i = goals.firstIndex(where: { $0.id == goal.id }) else { return }
        goals[i].progress = min(1, goals[i].progress + delta)
        if goals[i].isCompleted { notify(.goals, title: "Goal completed", message: goal.title) }
    }

    func complete(_ goal: Goal) {
        guard let i = goals.firstIndex(where: { $0.id == goal.id }), !goals[i].isCompleted else { return }
        goals[i].progress = 1
        notify(.goals, title: "Goal completed", message: goal.title)
    }

    // MARK: Expenses

    var totalIncome: Double { transactions.filter { $0.type == .income }.map(\.amount).reduce(0, +) }
    var totalExpense: Double { transactions.filter { $0.type == .expense }.map(\.amount).reduce(0, +) }
    var netBalance: Double { totalIncome - totalExpense }

    // MARK: Books & chapters

    var chaptersDone: Int { books.map(\.doneCount).reduce(0, +) }
    var chaptersTotal: Int { books.map { $0.chapters.count }.reduce(0, +) }

    func deleteBook(_ id: UUID) {
        books.removeAll { $0.id == id }
        if timerBookID == id { timerBookID = nil; timerChapterID = nil }
    }

    func upsertChapter(_ chapter: Chapter, in bookID: UUID) {
        guard let b = books.firstIndex(where: { $0.id == bookID }) else { return }
        if let c = books[b].chapters.firstIndex(where: { $0.id == chapter.id }) {
            books[b].chapters[c] = chapter
        } else {
            books[b].chapters.append(chapter)
        }
    }

    func deleteChapter(_ chapterID: UUID, in bookID: UUID) {
        guard let b = books.firstIndex(where: { $0.id == bookID }) else { return }
        books[b].chapters.removeAll { $0.id == chapterID }
        if timerChapterID == chapterID { timerChapterID = nil }
    }

    func toggleChapter(_ chapterID: UUID, in bookID: UUID) {
        guard let b = books.firstIndex(where: { $0.id == bookID }),
              let c = books[b].chapters.firstIndex(where: { $0.id == chapterID }) else { return }
        books[b].chapters[c].isDone.toggle()
    }

    func studiedHours(book: Textbook) -> Double {
        studyLogs.filter { $0.bookID == book.id }.map(\.hours).reduce(0, +)
    }

    func studiedHours(chapter: Chapter) -> Double {
        studyLogs.filter { $0.chapterID == chapter.id }.map(\.hours).reduce(0, +)
    }

    var todayStudyHours: Double {
        studyLogs.filter { Calendar.current.isDateInToday($0.date) }.map(\.hours).reduce(0, +)
    }

    // MARK: Study logging (also syncs to today's Daily Routine)

    func logStudy(bookID: UUID?, chapterID: UUID?, hours: Double, notes: String) {
        guard hours > 0 else { return }
        let book = books.first { $0.id == bookID }
        let chapter = book?.chapters.first { $0.id == chapterID }
        var title = book?.name ?? "Free study"
        if let chapter { title += " - \(chapter.title)" }

        studyLogs.insert(StudyLog(title: title,
                                  note: notes.isEmpty ? "Study session logged" : notes,
                                  hours: hours, date: .now, bookID: bookID, chapterID: chapterID), at: 0)

        let entry = "\(Date().clock24) \(title)"
        if let i = routines.firstIndex(where: { Calendar.current.isDateInToday($0.date) }) {
            routines[i].study += hours
            routines[i].timeline = routines[i].timeline.isEmpty ? entry : routines[i].timeline + ", " + entry
            routines[i].studyNotes = routines[i].studyNotes.isEmpty ? title : routines[i].studyNotes + "; " + title
        } else {
            routines.insert(RoutineLog(date: .now, study: hours, timeline: entry, studyNotes: title), at: 0)
        }
    }

    /// Logs the timer's elapsed time and resets it. `finished` = the countdown reached zero.
    func logTimerSession(finished: Bool) {
        let seconds = timer.elapsed
        guard seconds > 0 else { return }
        let minutes = max(seconds / 60, 1)
        logStudy(bookID: timerBookID, chapterID: timerChapterID,
                 hours: Double(seconds) / 3600, notes: "Timer session (\(minutes) min)")
        notify(.study,
               title: finished ? "Study session complete" : "Study session logged",
               message: "\(minutes) minute\(minutes == 1 ? "" : "s") added to your study log.",
               playSound: finished)
        if finished {
            SystemNotifier.post(title: "Study session complete", body: "\(minutes) minutes logged.")
        }
        timer.reset()
    }

    // MARK: Reminders

    private func checkReminders() {
        guard isUnlocked, !reminders.isEmpty else { return }
        let now = Date()
        let cal = Calendar.current
        let h = cal.component(.hour, from: now)
        let m = cal.component(.minute, from: now)
        let key = now.dayKey + String(format: " %02d:%02d", h, m)

        for i in reminders.indices {
            let r = reminders[i]
            guard r.enabled, r.hour == h, r.minute == m, r.lastFiredKey != key else { continue }
            reminders[i].lastFiredKey = key
            if !r.repeatsDaily { reminders[i].enabled = false }
            notify(.study, title: r.title, message: "Study reminder • \(r.timeString)", sound: r.sound)
            SystemNotifier.post(title: r.title, body: "Study reminder • \(r.timeString)")
        }
    }
}
