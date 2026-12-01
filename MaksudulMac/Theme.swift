import SwiftUI
import AppKit

// MARK: - Colors (deeper, higher-contrast palette)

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
    static let green       = Color(hex: 0x2F8A5B)
    static let greenDark   = Color(hex: 0x14573A)
    static let greenSoft   = Color(hex: 0xDDF3E8)
    static let greenBorder = Color(hex: 0x7FD3A8)
    static let purple      = Color(hex: 0x6D28D9)
    static let purpleSoft  = Color(hex: 0xEADFFD)
    static let ink         = Color(hex: 0x0B1220)
    static let muted       = Color(hex: 0x475569)
    static let faint       = Color.black.opacity(0.06)
    static let line        = Color(hex: 0xCBD5E1)
    /// Crisp 1pt border used on every card.
    static let glassBorder = Color.black.opacity(0.14)
    static let orange      = Color(hex: 0xB45309)
    static let orangeSoft  = Color(hex: 0xFDE9B8)
    static let red         = Color(hex: 0xC81E1E)
    static let navy        = Color(hex: 0x050816)

    /// Physics-based spring used for tab switches and modals.
    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.78)
}

// MARK: - Window height available to the current workspace (lets charts fit without scrolling)

struct ViewportHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = 700
}

extension EnvironmentValues {
    var viewportHeight: CGFloat {
        get { self[ViewportHeightKey.self] }
        set { self[ViewportHeightKey.self] = newValue }
    }
}

// MARK: - Real macOS translucency

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blending
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blending
    }
}

/// Makes the hosting window non-opaque so `.behindWindow` materials can blend with the desktop.
struct WindowTranslucency: NSViewRepresentable {
    final class Helper: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.isOpaque = false
            window?.backgroundColor = .clear
        }
    }

    func makeNSView(context: Context) -> NSView { Helper() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct GlassBackground: View {
    var body: some View {
        ZStack {
            VisualEffectView(material: .underWindowBackground, blending: .behindWindow)
            LinearGradient(colors: [Theme.green.opacity(0.10), Theme.purple.opacity(0.08), Color.clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Theme.green.opacity(0.16)).frame(width: 520, height: 520)
                .blur(radius: 100).offset(x: -380, y: -240)
            Circle().fill(Theme.purple.opacity(0.12)).frame(width: 560, height: 560)
                .blur(radius: 110).offset(x: 420, y: 260)
            WindowTranslucency().frame(width: 0, height: 0)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Glass card / modal

struct CardStyle: ViewModifier {
    var border: Color
    var radius: CGFloat
    var lineWidth: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(ZStack {
                shape.fill(.regularMaterial)
                shape.fill(Color.white.opacity(0.35))
            })
            .overlay(shape.strokeBorder(border, lineWidth: lineWidth))
            .shadow(color: Color.black.opacity(0.14), radius: 16, y: 8)
            .shadow(color: Color.black.opacity(0.08), radius: 1, y: 1)
    }
}

struct GlassModalStyle: ViewModifier {
    var radius: CGFloat = 26

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(ZStack {
                VisualEffectView(material: .popover, blending: .withinWindow)
                Color.white.opacity(0.35)
            })
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.black.opacity(0.2), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.35), radius: 40, y: 20)
    }
}

extension View {
    func card(border: Color = Theme.glassBorder, radius: CGFloat = 20, lineWidth: CGFloat = 1) -> some View {
        modifier(CardStyle(border: border, radius: radius, lineWidth: lineWidth))
    }

    func glassModal(radius: CGFloat = 26) -> some View {
        modifier(GlassModalStyle(radius: radius))
    }

    func inputField() -> some View {
        self.textFieldStyle(.plain)
            .font(.system(size: 14, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.85)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.black.opacity(0.18), lineWidth: 1))
    }
}

// MARK: - Buttons

struct FilledButtonStyle: ButtonStyle {
    var tint: Color = Theme.green
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(tint.opacity(configuration.isPressed ? 0.8 : 1)))
            .shadow(color: tint.opacity(0.35), radius: 6, y: 3)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.spring, value: configuration.isPressed)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    var tint: Color = Theme.green
    var fill: Color = Color.white.opacity(0.8)
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(tint)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(fill.opacity(configuration.isPressed ? 0.7 : 1)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(tint.opacity(0.5), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.spring, value: configuration.isPressed)
    }
}

// MARK: - Small components

struct Pill: View {
    let text: String
    var fg: Color = Theme.muted
    var bg: Color = Theme.faint

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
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
                if let icon { Image(systemName: icon).font(.system(size: 12, weight: .bold)) }
                Text(title)
                if let count {
                    Text("\(count)")
                        .font(.system(size: 10, weight: .heavy))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(Color.white.opacity(0.9)))
                        .foregroundStyle(selected ? Theme.ink : Theme.muted)
                }
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(selected ? Color.white : Theme.ink.opacity(0.7))
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Capsule().fill(selected ? selectedFill : Color.white.opacity(0.75)))
            .overlay(Capsule().strokeBorder(Color.black.opacity(selected ? 0 : 0.12), lineWidth: 1))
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
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.black.opacity(0.18), lineWidth: 1))
    }
}

struct ProgressBar: View {
    let value: Double
    var tint: Color = Theme.purple
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.1))
                Capsule().fill(tint)
                    .frame(width: geo.size.width * min(max(value, 0), 1))
                    .animation(Theme.spring, value: value)
            }
        }
        .frame(height: height)
    }
}

struct EmptyState: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var minHeight: CGFloat = 200

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 36)).foregroundStyle(Theme.muted.opacity(0.55))
            Text(title).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
            Text(message).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(action: action) { Label(actionTitle, systemImage: "plus") }
                    .buttonStyle(FilledButtonStyle())
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, minHeight: minHeight)
        .padding(24)
    }
}

/// Round profile picture (or initial) used in the top bar, sign-in and profile screens.
struct AvatarView: View {
    var data: Data?
    var initial: String
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let data, let image = NSImage(data: data) {
                Image(nsImage: image).resizable().scaledToFill()
            } else if initial.isEmpty {
                Image(systemName: "person.fill").font(.system(size: size * 0.42)).foregroundStyle(Theme.greenDark)
            } else {
                Text(String(initial.prefix(1)).uppercased())
                    .font(.system(size: size * 0.4, weight: .heavy)).foregroundStyle(Theme.greenDark)
            }
        }
        .frame(width: size, height: size)
        .background(Theme.greenSoft)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Theme.green.opacity(0.6), lineWidth: 2))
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
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(solid ? Color.white : tint)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(solid ? tint : tint.opacity(0.14)))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Text(title).font(.system(size: 22, weight: .heavy)).foregroundStyle(Theme.ink)
                    if let badge { Pill(text: badge, fg: tint, bg: tint.opacity(0.16)) }
                }
                Text(subtitle).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.muted)
            }
            Spacer()
            trailing()
        }
        .padding(20)
        .card()
    }
}

/// Standard glass modal layout (title, scrollable form, Cancel / Save). Closes via `store.activeSheet = nil`.
struct SheetContainer<Content: View>: View {
    @EnvironmentObject var store: AppStore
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
                            .font(.system(size: 11, weight: .heavy)).tracking(1.5).foregroundStyle(tint)
                    }
                    Text(title).font(.system(size: 22, weight: .heavy)).foregroundStyle(Theme.ink)
                }
                Spacer()
                Button { store.activeSheet = nil } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
                }
                .buttonStyle(.plain)
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 2)
            }
            .scrollBounceBehavior(.basedOnSize)
            HStack(spacing: 12) {
                Button("Cancel") { store.activeSheet = nil }
                    .buttonStyle(OutlineButtonStyle(tint: Theme.muted, fullWidth: true))
                    .keyboardShortcut(.cancelAction)
                Button(saveTitle) { onSave(); store.activeSheet = nil }
                    .buttonStyle(FilledButtonStyle(tint: tint, fullWidth: true))
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.5)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .glassModal()
    }
}

struct FormField<Content: View>: View {
    let label: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ink)
            content()
        }
    }
}

func formatTaka(_ value: Double) -> String {
    "৳" + String(format: value.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f" : "%.2f", value)
}
