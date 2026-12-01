import SwiftUI
import Combine

// MARK: - Root: Sign Up → Sign In → app

struct ContentView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ZStack {
            GlassBackground()
            Group {
                if store.profile == nil {
                    AuthView(mode: .signUp)
                } else if !store.isUnlocked {
                    AuthView(mode: .signIn)
                } else {
                    MainShell()
                }
            }
            .transition(.opacity.combined(with: .scale(scale: 0.97)))
        }
        .animation(Theme.spring, value: store.isUnlocked)
        .animation(Theme.spring, value: store.profile == nil)
    }
}

// MARK: - Auth

struct AuthView: View {
    enum Mode { case signUp, signIn }

    let mode: Mode
    @EnvironmentObject var store: AppStore

    @State private var name = ""
    @State private var username = ""
    @State private var password = ""
    @State private var photo: Data?
    @State private var errorText: String?

    // Forgot-password flow
    @State private var isRecovering = false
    @State private var recoveryIdentity = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var recoveryError: String?
    @State private var infoText: String?

    private var canSubmit: Bool {
        mode == .signUp
            ? !name.trimmingCharacters(in: .whitespaces).isEmpty && password.count >= 4
            : !password.isEmpty
    }

    /// True as soon as the typed username / email matches the saved profile.
    private var identityVerified: Bool {
        store.verifyIdentity(recoveryIdentity)
    }

    private var canSaveNewPassword: Bool {
        identityVerified && !newPassword.isEmpty && !confirmPassword.isEmpty
    }

    private var titleText: String {
        if mode == .signUp { return "Create your account" }
        if isRecovering { return "Reset your password" }
        return "Welcome back\(store.displayName.isEmpty ? "" : ", \(store.displayName)")"
    }

    private var subtitleText: String {
        if mode == .signUp { return "Your data stays on this Mac." }
        if isRecovering { return "Verify your username or email to continue." }
        return "Enter your password to unlock."
    }

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 22)).foregroundStyle(Color.white)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.green))

            VStack(spacing: 4) {
                Text(titleText)
                    .font(.system(size: 24, weight: .bold)).foregroundStyle(Theme.ink)
                Text(subtitleText)
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }

            if mode == .signUp {
                AvatarView(data: photo, initial: name, size: 84)
                HStack(spacing: 10) {
                    Button {
                        if let data = ImagePicker.pickProfileImageData() { photo = data }
                    } label: {
                        Label(photo == nil ? "Add Profile Pic" : "Change Profile Pic", systemImage: "camera")
                    }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.ink))
                    if photo != nil {
                        Button("Remove") { photo = nil }.buttonStyle(.plain).foregroundStyle(Theme.red)
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
                TextField("Name", text: $name).inputField()
                TextField("Username or email", text: $username).inputField()
                SecureField("Password (min. 4 characters)", text: $password).inputField()
                    .onSubmit(submit)

                if let errorText {
                    Text(errorText).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.red)
                }

                Button(action: submit) {
                    Text("Sign Up")
                }
                .buttonStyle(FilledButtonStyle(fullWidth: true))
                .disabled(!canSubmit)
                .opacity(canSubmit ? 1 : 0.5)
                .keyboardShortcut(.defaultAction)
            } else {
                AvatarView(data: store.profile?.photoData, initial: store.displayName, size: 84)

                if isRecovering {
                    recoveryForm
                } else {
                    signInForm
                }
            }
        }
        .padding(32)
        .frame(width: 420)
        .glassModal(radius: 28)
    }

    // MARK: Sign In form

    private var signInForm: some View {
        VStack(spacing: 12) {
            if let infoText {
                Text(infoText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.green)
                    .multilineTextAlignment(.center)
            }

            SecureField("Password", text: $password).inputField().onSubmit(submit)

            HStack {
                Spacer()
                Button("Forgot Password?") { startRecovery() }
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.green)
            }

            if let errorText {
                Text(errorText).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.red)
            }

            Button(action: submit) {
                Text("Unlock")
            }
            .buttonStyle(FilledButtonStyle(fullWidth: true))
            .disabled(!canSubmit)
            .opacity(canSubmit ? 1 : 0.5)
            .keyboardShortcut(.defaultAction)
        }
    }

    // MARK: Forgot-password form

    private var recoveryForm: some View {
        VStack(spacing: 12) {
            if !store.canRecoverPassword {
                Text("This account was created without a username or email, so it can't be verified for a reset.")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.red)
                    .multilineTextAlignment(.center)
            } else {
                // Step 1 — identity verification
                TextField("Username or email", text: $recoveryIdentity)
                    .inputField()
                    .onSubmit(verifyTapped)
                    .onChange(of: recoveryIdentity) { _, _ in
                        recoveryError = nil
                    }

                if identityVerified {
                    Label("Identity verified", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.green)
                } else {
                    if let recoveryError {
                        Text(recoveryError)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center)
                    }
                    Button(action: verifyTapped) {
                        Text("Verify")
                    }
                    .buttonStyle(FilledButtonStyle(fullWidth: true))
                    .disabled(recoveryIdentity.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(recoveryIdentity.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                    .keyboardShortcut(.defaultAction)
                }

                // Step 2 — new password (revealed as soon as the identity matches)
                if identityVerified {
                    SecureField("New Password (min. 4 characters)", text: $newPassword)
                        .inputField()
                        .onChange(of: newPassword) { _, _ in recoveryError = nil }
                    SecureField("Confirm New Password", text: $confirmPassword)
                        .inputField()
                        .onSubmit(saveNewPassword)
                        .onChange(of: confirmPassword) { _, _ in recoveryError = nil }

                    if let recoveryError {
                        Text(recoveryError)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center)
                    }

                    Button(action: saveNewPassword) {
                        Text("Save New Password")
                    }
                    .buttonStyle(FilledButtonStyle(fullWidth: true))
                    .disabled(!canSaveNewPassword)
                    .opacity(canSaveNewPassword ? 1 : 0.5)
                    .keyboardShortcut(.defaultAction)
                }
            }

            Button {
                cancelRecovery()
            } label: {
                Label("Back to Sign In", systemImage: "chevron.left")
            }
            .buttonStyle(OutlineButtonStyle(tint: Theme.ink))
        }
    }

    // MARK: Actions

    private func submit() {
        guard canSubmit else { return }
        switch mode {
        case .signUp:
            store.signUp(name: name.trimmingCharacters(in: .whitespaces),
                         username: username.trimmingCharacters(in: .whitespaces),
                         password: password, photo: photo)
        case .signIn:
            if !store.signIn(password: password) {
                errorText = "Incorrect password. Try again."
                password = ""
            }
        }
    }

    private func startRecovery() {
        errorText = nil
        infoText = nil
        password = ""
        recoveryIdentity = ""
        newPassword = ""
        confirmPassword = ""
        recoveryError = nil
        isRecovering = true
    }

    private func cancelRecovery() {
        isRecovering = false
        recoveryIdentity = ""
        newPassword = ""
        confirmPassword = ""
        recoveryError = nil
        errorText = nil
    }

    private func verifyTapped() {
        if !store.verifyIdentity(recoveryIdentity) {
            recoveryError = "Username or email does not match our records."
        }
    }

    private func saveNewPassword() {
        guard identityVerified else {
            recoveryError = "Username or email does not match our records."
            return
        }
        guard !newPassword.isEmpty, !confirmPassword.isEmpty else {
            recoveryError = "Please fill in both password fields."
            return
        }
        guard newPassword.count >= 4 else {
            recoveryError = "Password must be at least 4 characters."
            return
        }
        guard newPassword == confirmPassword else {
            recoveryError = "Passwords do not match."
            return
        }
        if store.resetPassword(newPassword: newPassword) {
            isRecovering = false
            recoveryIdentity = ""
            newPassword = ""
            confirmPassword = ""
            recoveryError = nil
            errorText = nil
            password = ""
            infoText = "Password updated. Sign in with your new password."
        } else {
            recoveryError = "Could not update the password. Please try again."
        }
    }
}

// MARK: - Main shell

struct MainShell: View {
    @EnvironmentObject var store: AppStore
    @State private var selection: Workspace = .habits

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                TopBar(selection: $selection)
                Divider().opacity(0.4)
                HStack(spacing: 0) {
                    Sidebar(selection: $selection)
                        .frame(width: 270)
                    ScrollView {
                        detail
                            .id(selection)
                            .padding(24)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 28)),
                                                    removal: .opacity))
                    }
                }
            }
            .animation(Theme.spring, value: selection)

            if let sheet = store.activeSheet {
                Color.black.opacity(0.22)
                    .ignoresSafeArea()
                    .onTapGesture { store.activeSheet = nil }
                    .transition(.opacity)
                SheetRouter(sheet: sheet)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .animation(Theme.spring, value: store.activeSheet)
    }

    @ViewBuilder private var detail: some View {
        switch selection {
        case .habits: HabitTrackerView()
        case .goals: GoalsView()
        case .analytics: AnalyticsView()
        case .speaking: SpeakingView()
        case .growth: GrowthTipsView()
        case .notifications: NotificationsView()
        case .expenses: ExpenseView()
        case .study: StudyView()
        case .routine: RoutineView()
        }
    }
}

// MARK: - Top bar

struct TopBar: View {
    @EnvironmentObject var store: AppStore
    @Binding var selection: Workspace

    var body: some View {
        HStack(spacing: 18) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 22)).foregroundStyle(Color.white)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.green))
            VStack(alignment: .leading, spacing: 2) {
                Text("Maksudul").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                Text("PRODUCTIVITY OS").font(.system(size: 11, weight: .bold)).tracking(1.5).foregroundStyle(Theme.green)
            }
            ClockPill()
            Spacer()

            Button { selection = .notifications } label: {
                Image(systemName: "bell")
                    .font(.system(size: 16)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.6)))
                    .overlay(Circle().stroke(Theme.glassBorder))
                    .overlay(alignment: .topTrailing) {
                        if store.unreadCount > 0 {
                            Text("\(store.unreadCount)")
                                .font(.system(size: 10, weight: .bold)).foregroundStyle(Color.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color(hex: 0xF0707F)))
                                .offset(x: 4, y: -4)
                        }
                    }
            }
            .buttonStyle(.plain)

            Button { store.signOut() } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
            .buttonStyle(OutlineButtonStyle(tint: Theme.red))

            Button { store.activeSheet = .profile } label: {
                HStack(spacing: 10) {
                    AvatarView(data: store.profile?.photoData, initial: store.displayName, size: 44)
                    Text(store.displayName).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24).padding(.vertical, 14)
        .background(.ultraThinMaterial)
    }
}

struct ClockPill: View {
    private static let formatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "hh:mm:ss a"; return f
    }()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            HStack(spacing: 8) {
                Image(systemName: "clock").foregroundStyle(Theme.muted)
                Text(Self.formatter.string(from: ctx.date))
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.ink.opacity(0.8))
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.55)))
        }
    }
}

// MARK: - Sidebar

struct Sidebar: View {
    @EnvironmentObject var store: AppStore
    @Binding var selection: Workspace

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("WORKSPACES")
                .font(.system(size: 12, weight: .bold)).tracking(1.5)
                .foregroundStyle(Theme.muted.opacity(0.8))
                .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 8)

            ForEach(Workspace.allCases) { ws in
                row(ws)
            }
            Spacer()
        }
        .padding(.horizontal, 14).padding(.bottom, 18)
        .background(.ultraThinMaterial)
        .overlay(alignment: .trailing) { Rectangle().fill(Color.white.opacity(0.6)).frame(width: 1) }
    }

    private func row(_ ws: Workspace) -> some View {
        let selected = selection == ws
        return Button { selection = ws } label: {
            HStack(spacing: 14) {
                Image(systemName: ws.icon).font(.system(size: 16)).frame(width: 22)
                Text(ws.rawValue).font(.system(size: 15, weight: .semibold))
                Spacer()
                if ws == .notifications, store.unreadCount > 0 {
                    Text("\(store.unreadCount)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(selected ? Theme.ink : Color.white)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(selected ? Color.white : Color(hex: 0xE5484D)))
                }
            }
            .foregroundStyle(selected ? Color.white : Theme.ink.opacity(0.75))
            .padding(.horizontal, 18).padding(.vertical, 13)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(selected ? ws.accent : Color.clear))
            .shadow(color: selected ? ws.accent.opacity(0.35) : .clear, radius: 8, y: 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
