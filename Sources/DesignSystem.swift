import SwiftUI

enum RoomArtwork {
    static let icon: NSImage = {
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String,
           let resources = Bundle.main.resourceURL,
           let image = NSImage(contentsOf: resources.appendingPathComponent(name)) { return image }
        return NSApplication.shared.applicationIconImage
    }()
}

enum RoomTheme {
    /// The icon's mint, deepened so white text on prominent buttons stays readable.
    static let accent = Color(red: 0.12, green: 0.66, blue: 0.42)
    static let canvas = dynamic(light: NSColor(srgbRed: 0.965, green: 0.965, blue: 0.972, alpha: 1),
                                dark: NSColor(srgbRed: 0.085, green: 0.09, blue: 0.10, alpha: 1))
    static let surface = dynamic(light: .white,
                                 dark: NSColor(srgbRed: 0.125, green: 0.13, blue: 0.145, alpha: 1))
    static let line = Color.primary.opacity(0.07)
    static let coffee = Color(red: 1, green: 0.867, blue: 0)
    static let radius: CGFloat = 13

    private static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }
}

struct RoomHeader: View {
    let title: String
    let subtitle: String
    /// Kept for call sites; the toolbar already names the page, so it is not drawn.
    var eyebrow: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 20, weight: .semibold)).tracking(-0.3)
            Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct RoomSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: RoomTheme.radius, style: .continuous)
        content.background(RoomTheme.surface, in: shape)
            .overlay(shape.strokeBorder(RoomTheme.line))
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.04), radius: 6, y: 2)
    }
}

struct RoomPage: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(.horizontal, 22).padding(.top, 16).padding(.bottom, 22)
            .frame(maxWidth: 1080, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
    }
}

extension View {
    func roomSurface() -> some View { modifier(RoomSurface()) }
    func roomPage() -> some View { modifier(RoomPage()) }
}

struct RoomGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            configuration.label.font(.system(size: 13, weight: .semibold)).foregroundStyle(.primary)
            configuration.content.frame(maxWidth: .infinity, alignment: .leading)
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).roomSurface()
    }
}

/// Small tinted squircle holding an SF Symbol; used in card titles and the sidebar.
struct RoomGlyph: View {
    let icon: String
    var color: Color = RoomTheme.accent
    var size: CGFloat = 22
    var body: some View {
        Image(systemName: icon).font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(color).frame(width: size, height: size)
            .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct RoomCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    init(_ title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title; self.icon = icon; self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                RoomGlyph(icon: icon)
                Text(title).font(.system(size: 13, weight: .semibold))
            }
            content
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).roomSurface()
    }
}

struct RoomBadge: View {
    let text: String
    var color: Color = RoomTheme.accent
    var body: some View {
        HStack(spacing: 5) { Circle().fill(color).frame(width: 5, height: 5); Text(text) }
            .font(.system(size: 10, weight: .semibold)).foregroundStyle(color)
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(color.opacity(0.10), in: Capsule())
    }
}

struct RoomSearch: View {
    @Binding var text: String
    var prompt = L("Uygulama ara", "Search apps")
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(prompt, text: $text).textFieldStyle(.plain)
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain).help(L("Aramayı temizle", "Clear search"))
            }
        }.padding(.horizontal, 10).padding(.vertical, 7)
            .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

struct RoomAppIcon: View {
    var icon = "app.fill"
    var color: Color = RoomTheme.accent
    var body: some View {
        Image(systemName: icon).font(.system(size: 14, weight: .medium))
            .foregroundStyle(color).frame(width: 32, height: 32)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct RoomKeyStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    var prominent = false
    var color: Color = RoomTheme.accent
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? 1 : 0.4)
            .foregroundStyle(prominent ? Color.white : Color.primary)
            .background(prominent ? color : Color.primary.opacity(configuration.isPressed ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(prominent ? Color.clear : RoomTheme.line))
            .brightness(prominent && configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

func roomAppName(_ package: String, launcherApps: [LauncherApp]) -> String {
    if let app = launcherApps.first(where: { $0.package == package }) { return app.label }
    let names = ["com.google.android.youtube.tv": "YouTube", "com.android.vending": "Google Play",
                 "com.amazon.amazonvideo.livingroom": "Prime Video", "io.github.adbroom.launcher": "ADBroom Launcher",
                 "com.google.android.youtube.tvmusic": "YouTube Music", "com.netflix.ninja": "Netflix"]
    return names[package] ?? package
}

func roomAppSymbol(_ package: String) -> String {
    if package == LauncherBridge.package { return "house.fill" }
    if package.contains("music") { return "music.note" }
    if package.contains("vending") { return "bag.fill" }
    if package.contains("tvcenter") { return "antenna.radiowaves.left.and.right" }
    if package.contains("androidbox") { return "airplay.video" }
    if package.contains("mediaplayer") { return "play.circle.fill" }
    if package.contains("youtube") || package.contains("amazonvideo") || package.contains("netflix") || package.contains("TV") { return "play.rectangle.fill" }
    return "square.stack"
}

func roomAppColor(_ package: String) -> Color {
    if package.contains("music") { return .pink }
    if package.contains("youtube") || package.contains("netflix") { return .red }
    if package.contains("amazon") { return .cyan }
    if package.contains("vending") { return .green }
    return RoomTheme.accent
}
