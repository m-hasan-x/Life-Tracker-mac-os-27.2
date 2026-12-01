import SwiftUI
import Combine

struct HabitTrackerView: View {
    @EnvironmentObject var store: AppStore
    @State private var trigger = ""
    @State private var action = ""

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: 3)

    var body: some View {
        VStack(spacing: 24) {
            header
            if store.habits.isEmpty {
                EmptyState(icon: "checkmark.circle", title: "No habits yet",
                           message: "Create your first daily habit to start building a streak.",
                           actionTitle: "New Habit") { store.activeSheet = .habit(nil) }
                    .card()
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(store.habits) { habit in
                        HabitCard(habit: habit)
                    }
                }
            }
            stackingEngine
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily Core Habits").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                Text("Build consistency with streaks, stacks & reference documents")
                    .font(.system(size: 14)).foregroundStyle(Theme.muted)
            }
            Spacer()
            Button { store.activeSheet = .reset } label: { Label("3-Min Reset", systemImage: "wind") }
                .buttonStyle(OutlineButtonStyle(tint: Theme.green, fill: Theme.greenSoft))
            Button { store.activeSheet = .habit(nil)} label: { Label("New Habit", systemImage: "plus") }
                .buttonStyle(FilledButtonStyle())
        }
        .padding(20)
        .card()
    }

    private var stackingEngine: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("Habit Stacking Engine", systemImage: "square.stack.3d.up")
                    .font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.ink)
                Spacer()
                Text("Link habits sequentially for automatic flow")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            HStack(alignment: .bottom, spacing: 16) {
                FormField(label: "After I currently...") {
                    TextField("e.g. Finish morning espresso", text: $trigger).inputField()
                }
                FormField(label: "I will immediately...") {
                    TextField("e.g. Solve 5 Higher Math CQ questions", text: $action).inputField()
                }
                Button {
                    store.addStack(trigger: trigger, action: action)
                    trigger = ""; action = ""
                } label: { Label("Stack Habit", systemImage: "plus") }
                .buttonStyle(FilledButtonStyle())
                .padding(.bottom, 1)
            }
            if !store.stacks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(store.stacks) { stack in
                        HStack(spacing: 6) {
                            Text("After").foregroundStyle(Theme.muted)
                            Text(stack.trigger).fontWeight(.bold)
                            Text("→").foregroundStyle(Theme.muted)
                            Text(stack.action).fontWeight(.bold)
                            Button { store.remove(stack.id, \.stacks) } label: {
                                Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                            }
                            .buttonStyle(.plain).foregroundStyle(Theme.muted)
                        }
                        .font(.system(size: 13))
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(Capsule().fill(Color.white.opacity(0.6)))
                        .overlay(Capsule().stroke(Theme.glassBorder))
                    }
                }
            }
        }
        .padding(22)
        .card()
    }
}

struct HabitCard: View {
    @EnvironmentObject var store: AppStore
    let habit: Habit

    var body: some View {
        let done = habit.isDoneToday
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Button { withAnimation(Theme.spring) { store.toggle(habit) } } label: {
                    Image(systemName: "checkmark")
                        .opacity(done ? 1 : 0)
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(Color.white)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(done ? Theme.green : Color.white.opacity(0.7)))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(done ? Theme.green : Theme.line, lineWidth: 1.5))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 4) {
                    Text(habit.title)
                        .font(.system(size: 16, weight: .bold))
                        .strikethrough(done)
                        .foregroundStyle(done ? Theme.muted : Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(habit.timeRange)
                        .font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                Button { store.remove(habit.id, \.habits) } label: {
                    Image(systemName: "trash").foregroundStyle(Theme.muted.opacity(0.6))
                }
                .buttonStyle(.plain)
            }

            Label(habit.reference, systemImage: "paperclip")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.greenDark)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.greenSoft))

            Divider()

            HStack {
                Label("\(habit.streak) days", systemImage: "flame.fill")
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.orange)
                Spacer()
                Pill(text: habit.frequency)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(border: done ? Theme.greenBorder : Theme.glassBorder, radius: 22, lineWidth: 1.5)
    }
}

// MARK: - 3-minute reset

struct ResetSheet: View {
    @EnvironmentObject var store: AppStore
    @State private var remaining = 180
    @State private var running = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "wind").font(.system(size: 34)).foregroundStyle(Theme.green)
            Text("3-Minute Reset").font(.system(size: 22, weight: .bold))
            Text("Close your eyes, breathe slowly in for 4 and out for 6.")
                .foregroundStyle(Theme.muted)
            Text(String(format: "%02d:%02d", remaining / 60, remaining % 60))
                .font(.system(size: 54, weight: .bold, design: .monospaced))
            ProgressBar(value: 1 - Double(remaining) / 180, tint: Theme.green)
            HStack(spacing: 12) {
                Button(running ? "Pause" : (remaining == 180 ? "Start" : "Resume")) { running.toggle() }
                    .buttonStyle(FilledButtonStyle(fullWidth: true))
                Button("Close") { store.activeSheet = nil }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.muted, fullWidth: true))
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(30)
        .frame(width: 420)
        .glassModal()
        .onReceive(timer) { _ in
            guard running else { return }
            if remaining > 0 { remaining -= 1 } else { running = false }
        }
    }
}
