import SwiftUI
import Combine

struct SpeakingView: View {
    @EnvironmentObject var store: AppStore

    enum Tab { case video, voice, logs }

    @State private var tab: Tab = .video
    @State private var languageChoice: String?
    @State private var isRecording = false
    @State private var seconds = 0
    @State private var showAddLanguage = false
    @State private var newLanguage = ""

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var language: String { languageChoice ?? store.settings.languages.first ?? "English (US)" }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if tab != .logs { controls.padding(20) }
            Group {
                switch tab {
                case .video: stage(icon: "video", hint: "Camera preview appears here", mode: "Video")
                case .voice: stage(icon: "mic", hint: "Microphone level appears here", mode: "Voice")
                case .logs: logs
                }
            }
            .padding([.horizontal, .bottom], 20)
        }
        .card(radius: 22)
        .onReceive(timer) { _ in if isRecording { seconds += 1 } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                Image(systemName: "film").font(.system(size: 20)).foregroundStyle(Theme.purple)
                    .frame(width: 52, height: 52)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.purple.opacity(0.12)))
                VStack(alignment: .leading, spacing: 4) {
                    Text("MacBook Media & Speaking Studio").font(.system(size: 21, weight: .bold))
                    Text("Vocal speech practice, live presentation recording & rehearsal review")
                        .font(.system(size: 13)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Pill(text: "Saved Locally", fg: Theme.greenDark, bg: Theme.greenSoft)
            }
            HStack(spacing: 10) {
                tabButton("Video Studio (Webcam)", "video", .video)
                tabButton("Voice Studio (Mic)", "mic", .voice)
                tabButton("Practice Logs (\(store.practiceLogs.count))", "film", .logs)
            }
        }
        .padding(20)
    }

    private func tabButton(_ title: String, _ icon: String, _ t: Tab) -> some View {
        Button { withAnimation(Theme.spring) { tab = t } } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tab == t ? Color.white : Theme.muted)
                .padding(.horizontal, 18).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tab == t ? Theme.purple : Color.clear))
        }
        .buttonStyle(.plain)
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Label("Speech Language:", systemImage: "character.bubble")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.ink.opacity(0.75))
            Picker("", selection: Binding(get: { language }, set: { languageChoice = $0 })) {
                ForEach(store.settings.languages, id: \.self) { Text($0).tag($0) }
            }
            .labelsHidden().frame(width: 160)
            Button("+ Add Language") { showAddLanguage = true }
                .buttonStyle(.plain).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.purple)
                .popover(isPresented: $showAddLanguage) {
                    HStack {
                        TextField("Language name", text: $newLanguage).frame(width: 160)
                        Button("Add") {
                            let l = newLanguage.trimmingCharacters(in: .whitespaces)
                            if !l.isEmpty, !store.settings.languages.contains(l) {
                                store.settings.languages.append(l)
                                languageChoice = l
                            }
                            newLanguage = ""; showAddLanguage = false
                        }
                    }
                    .padding(14)
                }
            Spacer()
            Text("DURATION:").font(.system(size: 12, weight: .bold)).tracking(1).foregroundStyle(Theme.muted)
            Text(String(format: "%02d:%02d", seconds / 60, seconds % 60))
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .padding(.horizontal, 18).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.glassBorder))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.4)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.glassBorder))
    }

    private func stage(icon: String, hint: String, mode: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.navy)
            VStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 44)).foregroundStyle(.white.opacity(0.25))
                Text(hint).foregroundStyle(.white.opacity(0.35))
            }
            VStack {
                HStack {
                    if isRecording {
                        Label("REC", systemImage: "circle.fill")
                            .font(.system(size: 12, weight: .bold)).foregroundStyle(Color(hex: 0xFF5A5F))
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Capsule().fill(.white.opacity(0.1)))
                    }
                    Spacer()
                }
                Spacer()
                Button { toggleRecording(mode: mode) } label: {
                    Label(isRecording ? "Stop & Save" : "Start Recording",
                          systemImage: isRecording ? "stop.fill" : "record.circle")
                }
                .buttonStyle(FilledButtonStyle(tint: isRecording ? Theme.red : Theme.purple))
            }
            .padding(20)
        }
        .frame(height: 440)
    }

    private func toggleRecording(mode: String) {
        if isRecording {
            store.practiceLogs.insert(PracticeLog(language: language, mode: mode, seconds: seconds, date: .now), at: 0)
            isRecording = false
        } else {
            seconds = 0
            isRecording = true
        }
    }

    @ViewBuilder private var logs: some View {
        if store.practiceLogs.isEmpty {
            EmptyState(icon: "film", title: "No practice logs yet",
                       message: "Record a session in Video or Voice Studio to see it here.")
        } else {
            VStack(spacing: 10) {
                ForEach(store.practiceLogs) { log in
                    HStack {
                        Image(systemName: log.mode == "Video" ? "video" : "mic").foregroundStyle(Theme.purple)
                        Text("\(log.mode) practice • \(log.language)").font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Text(String(format: "%02d:%02d", log.seconds / 60, log.seconds % 60))
                            .font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted)
                        Text(log.date, style: .time).font(.system(size: 13)).foregroundStyle(Theme.muted)
                        Button { store.remove(log.id, \.practiceLogs) } label: { Image(systemName: "trash") }
                            .buttonStyle(.plain).foregroundStyle(Theme.muted)
                    }
                    .padding(14)
                    .card(radius: 14)
                }
            }
        }
    }
}
