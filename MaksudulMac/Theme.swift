import SwiftUI

// MARK: - Colors

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

enum Theme {
    static let green       = Color(hex: 0x3F9668)
    static let greenDark   = Color(hex: 0x1F6B47)
    static let greenSoft   = Color(hex: 0xEAF8F1)
    static let greenBorder = Color(hex: 0xA9E8CB)
    static let purple      = Color(hex: 0x7C3AED)
    static let purpleSoft  = Color(hex: 0xF1EAFE)
    static let ink         = Color(hex: 0x0F172A)
    static let muted       = Color(hex: 0x64748B)
    static let faint       = Color(hex: 0xF1F5F9)
    static let canvas      = Color(hex: 0xF8FBFA)
    static let line        = Color(hex: 0xE5EAF0)
    static let orange      = Color(hex: 0xD97706)
    static let orangeSoft  = Color(hex: 0xFEF3C7)
    static let red         = Color(hex: 0xDC2626)
    static let navy        = Color(hex: 0x050816)
}

// MARK: - Card

struct CardStyle: ViewModifier {
    var border: Color
    var radius: CGFloat
    var lineWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(border, lineWidth: lineWidth))
            .shadow(color: Color.black.opacity(0.03), radius: 8, y: 2)
    }
}

extension View {
    func card(border: Color = Theme.line, radius: CGFloat = 20, lineWidth: CGFloat = 1) -> some View {
        modifier(CardStyle(border: border, radius: radius, lineWidth: lineWidth))
    }

    func inputField() -> some View {
        self.textFieldStyle(.plain)
            .font(.system(size: 14))
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

// MARK: - Buttons

struct FilledButtonStyle: ButtonStyle {
    var tint: Color = Theme.green
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(tint.opacity(configuration.isPressed ? 0.8 : 1)))
    }
}

struct OutlineButtonStyle: ButtonStyle {
    var tint: Color = Theme.green
    var fill: Color = Color.white
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(fill.opacity(configuration.isPressed ? 0.7 : 1)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Small components

struct Pill: View {
    let text: String
    var fg: Color = Theme.muted
    var bg: Color = Theme.faint

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(fg)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(bg))
    }
}

struct FilterChip: View {
    let title: String
    var icon: String? = nil
    var count: Int? = nil
    let selected: Bool
    var selectedFill: Color = Theme.ink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon).font(.system(size: 12, weight: .semibold)) }
                Text(title)
                if let count {
                    Text("\(count)")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(selected ? Color.white.opacity(0.9) : Color.white))
                        .foregroundStyle(selected ? Theme.ink : Theme.muted)
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(selected ? Color.white : Theme.muted)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Capsule().fill(selected ? selectedFill : Theme.faint))
        }
        .buttonStyle(.plain)
    }
}

struct SearchField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
            TextField(prompt, text: $text).textFieldStyle(.plain)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

struct ProgressBar: View {
    let value: Double
    var tint: Color = Theme.purple
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: 0xE8EDF3))
                Capsule().fill(tint).frame(width: geo.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: height)
    }
}

/// Rounded icon tile + title + subtitle + trailing actions, used at the top of every workspace.
struct PageHeader<Trailing: View>: View {
    let icon: String
    var tint: Color = Theme.green
    var solid = false
    let title: String
    var badge: String? = nil
    let subtitle: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(solid ? Color.white : tint)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(solid ? tint : tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Text(title).font(.system(size: 21, weight: .bold)).foregroundStyle(Theme.ink)
                    if let badge { Pill(text: badge, fg: tint, bg: tint.opacity(0.14)) }
                }
                Text(subtitle).font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            Spacer()
            trailing()
        }
        .padding(20)
        .card()
    }
}

/// Standard modal layout (title, scrollable form, Cancel / Save).
struct SheetContainer<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    var subtitle: String? = nil
    var saveTitle = "Save"
    var tint: Color = Theme.green
    var canSave = true
    let onSave: () -> Void
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    if let subtitle {
                        Text(subtitle.uppercased())
                            .font(.system(size: 11, weight: .bold)).tracking(1.5).foregroundStyle(tint)
                    }
                    Text(title).font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
                }
                .buttonStyle(.plain)
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 12) {
                Button("Cancel") { dismiss() }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.muted, fill: Theme.faint, fullWidth: true))
                    .keyboardShortcut(.cancelAction)
                Button(saveTitle) { onSave(); dismiss() }
                    .buttonStyle(FilledButtonStyle(tint: tint, fullWidth: true))
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.5)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(minWidth: 440, minHeight: 360)
        .background(Color.white)
    }
}

struct FormField<Content: View>: View {
    let label: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink)
            content()
        }
    }
}

func formatTaka(_ value: Double) -> String {
    "৳" + String(format: value.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f" : "%.2f", value)
}
