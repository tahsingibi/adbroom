import SwiftUI

// ADBroom is one window: a graphite TV remote. The keys on the remote's bottom edge slide a
// drawer out to its right that shows only that section (Screen, Apps, Launcher, Packages,
// General). Keyboard shortcuts stay on the keys.

enum RemotePalette {
    static let bodyTop = Color(red: 0.20, green: 0.21, blue: 0.235)
    static let bodyBottom = Color(red: 0.105, green: 0.11, blue: 0.125)
    static let key = Color(red: 0.25, green: 0.26, blue: 0.29)
    static let keyDeep = Color(red: 0.155, green: 0.16, blue: 0.18)
    static let ink = Color.white.opacity(0.9)
    static let engrave = Color.white.opacity(0.4)
    static let power = Color(red: 0.93, green: 0.30, blue: 0.27)
    static let drawerTop = Color(red: 0.135, green: 0.14, blue: 0.158)
    static let drawer = Color(red: 0.095, green: 0.10, blue: 0.112)
}

struct RemoteWindow: View {
    @EnvironmentObject var tv: TVModel
    @EnvironmentObject var navigation: AppNavigation
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Remote body size; the window is transparent around it so only the remote shows.
    static let remoteSize = CGSize(width: 264, height: 740)
    static let drawerWidth: CGFloat = 600
    /// How far the drawer tucks in behind the remote.
    static let tuck: CGFloat = 40
    /// Transparent margin that keeps the soft shadows inside the window.
    static let margin: CGFloat = 22

    /// The window is widened before the drawer slides out and narrowed only after it has slid
    /// back, so the window never resizes mid-animation and the remote never moves.
    @State private var expanded = false
    @State private var shown: AppPage?

    private var spring: Animation? { reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.9) }
    private var windowHeight: CGFloat { Self.remoteSize.height + Self.margin * 2 }
    private var collapsedWidth: CGFloat { Self.remoteSize.width + Self.margin * 2 }
    private var expandedWidth: CGFloat { collapsedWidth + Self.drawerWidth - Self.tuck }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Drawer layer: clipped to the area right of the remote's tucked edge, so it slides
            // out from behind the remote and never shows on the remote's left.
            ZStack(alignment: .leading) {
                if let page = shown {
                    Drawer(page: page, tuck: Self.tuck)
                        .frame(width: Self.drawerWidth, height: Self.remoteSize.height - 56)
                        .transition(.offset(x: -Self.drawerWidth).combined(with: .opacity))
                }
            }
            .frame(width: Self.drawerWidth + Self.margin, height: windowHeight, alignment: .leading)
            .clipped()
            .offset(x: Self.margin + Self.remoteSize.width - Self.tuck)

            RemoteBody()
                .frame(width: Self.remoteSize.width, height: Self.remoteSize.height)
                .padding(Self.margin)
        }
        .frame(width: expanded ? expandedWidth : collapsedWidth, height: windowHeight, alignment: .topLeading)
        .background(WindowConfigurator())
        .onChange(of: navigation.section) { _, page in
            if let page {
                if expanded {
                    shown = page   // switching sections: swap content in place
                } else {
                    var instant = Transaction(); instant.disablesAnimations = true
                    withTransaction(instant) { expanded = true }
                    DispatchQueue.main.async { withAnimation(spring) { shown = page } }
                }
            } else if let spring {
                withAnimation(spring, completionCriteria: .logicallyComplete) { shown = nil } completion: {
                    if navigation.section == nil { expanded = false }
                }
            } else {
                shown = nil; expanded = false
            }
        }
    }
}

/// Turns the hosting window into a frameless, transparent "device": no title bar, no
/// traffic lights, no background; it is moved by dragging the remote itself.
struct WindowConfigurator: NSViewRepresentable {
    /// The remote's window, used by `WindowDragArea` to move it.
    static weak var window: NSWindow?
    func makeNSView(context: Context) -> NSView { ConfiguringView() }
    func updateNSView(_ nsView: NSView, context: Context) {}

    final class ConfiguringView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            WindowConfigurator.window = window
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false   // the remote and drawer draw their own shadows
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
            window.isMovableByWindowBackground = true
            for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
                window.standardWindowButton(button)?.isHidden = true
            }
        }
    }
}

// MARK: - Drawer

struct Drawer: View {
    @EnvironmentObject var tv: TVModel
    @EnvironmentObject var navigation: AppNavigation
    let page: AppPage
    var tuck: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: page.icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(RoomTheme.accent)
                Text(page.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Button { navigation.section = nil } label: {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.07), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
                .help(L("Paneli kapat", "Close panel"))
            }
            .padding(.horizontal, 18).frame(height: 50)
            .background(WindowDragArea())
            Divider().opacity(0.4)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !tv.lastMessage.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill").foregroundStyle(RoomTheme.accent)
                    Text(tv.lastMessage).lineLimit(3)
                    Spacer(minLength: 0)
                    Button { tv.lastMessage = "" } label: { Image(systemName: "xmark") }.buttonStyle(.plain)
                        .help(L("Bildirimi kapat", "Dismiss message"))
                }
                .font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(12)
            }
        }
        .padding(.leading, tuck)   // keep content clear of the part hidden behind the remote
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 30,
                                   topTrailingRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [RemotePalette.drawerTop, RemotePalette.drawer], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 30,
                                   topTrailingRadius: 30, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.12), .white.opacity(0.02), .black.opacity(0.4)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 1)
        )
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 30,
                                          topTrailingRadius: 30, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 16, y: 8)
    }

    @ViewBuilder private var content: some View {
        if page == .general {
            GeneralView()
        } else if tv.toolsMissing {
            SetupView()
        } else if !tv.connected {
            ConnectHelpView()
        } else {
            switch page {
            case .screen: ScreenView()
            case .apps: AppsView()
            case .launcher: LauncherView().id(tv.serial)
            case .packages: PackagesView()
            case .general: GeneralView()
            }
        }
    }
}

// MARK: - Remote body

struct RemoteBody: View {
    @EnvironmentObject var tv: TVModel
    @EnvironmentObject var updates: UpdateModel
    @EnvironmentObject var navigation: AppNavigation
    @State private var connectionOpen = false
    @State private var typingOpen = false

    var body: some View {
        VStack(spacing: 0) {
            // IR window with the connection light, flanked by the window controls.
            ZStack {
                Capsule().fill(Color.black.opacity(0.55)).frame(width: 46, height: 7)
                    .overlay(Circle().fill(lightColor).frame(width: 4, height: 4).shadow(color: lightColor, radius: 3))
                HStack {
                    WindowDot(icon: "xmark", label: L("Kapat", "Close")) { NSApp.keyWindow?.performClose(nil) }
                    WindowDot(icon: "minus", label: L("Küçült", "Minimize")) { NSApp.keyWindow?.miniaturize(nil) }
                    Spacer()
                }
                .padding(.horizontal, 30)
            }
            .padding(.top, 18)

            display.padding(.horizontal, 18).padding(.top, 14)

            VStack(spacing: 0) {
                HStack {
                    RemoteKey(icon: "power", tint: RemotePalette.power, size: 40,
                              label: L("Aç / kapat (sağ tık: uyandır veya beklemeye al)", "Power (right-click: wake or standby)")) {
                        tv.key("KEYCODE_POWER")
                    }
                    .contextMenu {
                        Button(L("TV'yi uyandır (Wake-on-LAN dahil)", "Wake TV (incl. Wake-on-LAN)")) { Task { await tv.powerOn() } }
                        Button(L("Beklemeye al", "Standby")) { tv.powerOff() }
                    }
                    Spacer()
                    RemoteKey(icon: "keyboard", size: 34, label: L("TV'ye yaz", "Type on TV")) { typingOpen = true }
                        .popover(isPresented: $typingOpen, arrowEdge: .bottom) { TypePopover() }
                    Spacer()
                    RemoteKey(icon: "mic.fill", size: 34, label: L("Asistan", "Assistant")) { tv.key("KEYCODE_SEARCH") }
                    Spacer()
                    RemoteKey(icon: "rectangle.portrait.and.arrow.right", size: 40, label: L("Kaynak", "Input")) { tv.key("KEYCODE_TV_INPUT") }
                }
                .padding(.horizontal, 20).padding(.top, 16)

                DPadRing().padding(.top, 16)

                HStack(spacing: 22) {
                    RemoteKey(icon: "arrow.uturn.backward", label: L("Geri", "Back")) { tv.key("KEYCODE_BACK") }
                        .keyboardShortcut(.delete, modifiers: [])
                    RemoteKey(icon: "house.fill", label: L("Ana ekran", "Home")) { tv.key("KEYCODE_HOME") }
                        .keyboardShortcut("h", modifiers: [])
                    RemoteKey(icon: "line.3.horizontal", label: L("Menü", "Menu")) { tv.key("KEYCODE_MENU") }
                }
                .padding(.top, 16)

                HStack(alignment: .center, spacing: 0) {
                    Rocker(title: L("SES", "VOL"), up: "KEYCODE_VOLUME_UP", down: "KEYCODE_VOLUME_DOWN", upKey: "=", downKey: "-")
                    Spacer()
                    VStack(spacing: 12) {
                        RemoteKey(icon: "speaker.slash.fill", size: 36, label: L("Sessiz", "Mute")) { tv.key("KEYCODE_VOLUME_MUTE") }
                            .keyboardShortcut("m", modifiers: [])
                        RemoteKey(icon: "gearshape.fill", size: 36, label: L("TV ayarları", "TV settings")) { tv.key("KEYCODE_SETTINGS") }
                    }
                    Spacer()
                    Rocker(title: L("KANAL", "CH"), up: "KEYCODE_CHANNEL_UP", down: "KEYCODE_CHANNEL_DOWN", upKey: "]", downKey: "[")
                }
                .padding(.horizontal, 28).padding(.top, 16)

                HStack(spacing: 14) {
                    RemoteKey(icon: "backward.fill", size: 36, label: L("Geri sar", "Rewind")) { tv.key("KEYCODE_MEDIA_REWIND") }
                    RemoteKey(icon: "playpause.fill", size: 46, label: L("Oynat veya duraklat", "Play or pause")) { tv.key("KEYCODE_MEDIA_PLAY_PAUSE") }
                        .keyboardShortcut(.space, modifiers: [])
                    RemoteKey(icon: "forward.fill", size: 36, label: L("İleri sar", "Fast forward")) { tv.key("KEYCODE_MEDIA_FAST_FORWARD") }
                }
                .padding(.top, 16)
            }
            .disabled(!tv.connected)
            .opacity(tv.connected ? 1 : 0.45)

            Spacer(minLength: 12)
            tools.padding(.horizontal, 12)

            HStack(spacing: 6) {
                Image(nsImage: RoomArtwork.icon).resizable().frame(width: 13, height: 13).opacity(0.8)
                Text("ADBroom").font(.system(size: 10.5, weight: .semibold, design: .rounded)).tracking(1.5)
            }
            .foregroundStyle(RemotePalette.engrave)
            .padding(.top, 12).padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WindowDragArea())   // grab the remote anywhere between the keys to move it
        .background(
            RoundedRectangle(cornerRadius: 50, style: .continuous)
                .fill(LinearGradient(colors: [RemotePalette.bodyTop, RemotePalette.bodyBottom], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 50, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.02), .black.opacity(0.4)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 16, y: 10)
        .foregroundStyle(RemotePalette.ink)
    }

    private var lightColor: Color { tv.connected ? .green : tv.state == .idle ? .gray : .orange }

    // MARK: Display

    /// The remote's small screen: which TV, its state or the last message. Tap to connect.
    private var display: some View {
        Button { connectionOpen = true } label: {
            HStack(spacing: 9) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(tv.toolsMissing ? L("adb kurulu değil", "adb not installed") : tv.statusText)
                        .font(.system(size: 12, weight: .semibold)).lineLimit(1)
                    Text(subtitle).font(.system(size: 10, design: .monospaced)).foregroundStyle(RemotePalette.engrave).lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).foregroundStyle(RemotePalette.engrave)
            }
            .padding(.horizontal, 12).frame(height: 44)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.white.opacity(0.06)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(L("Bağlantı", "Connection"))
        .popover(isPresented: $connectionOpen, arrowEdge: .trailing) {
            ConnectionPopover(openGuide: { navigation.section = .general })
        }
    }

    private var subtitle: String {
        if !tv.lastMessage.isEmpty { return tv.lastMessage }
        if tv.toolsMissing { return "brew install android-platform-tools" }
        return tv.target.isEmpty ? L("IP girmek için dokun", "Tap to enter the TV's IP") : tv.target
    }

    // MARK: Section keys

    private var tools: some View {
        HStack(spacing: 0) {
            toolKey(.screen, "tv", L("Ekran", "Screen"))
            toolKey(.apps, "square.grid.2x2", L("Uygulama", "Apps"))
            toolKey(.launcher, "house", "Launcher")
            toolKey(.packages, "shippingbox", L("Paket", "Packages"))
            toolKey(.general, "gearshape", L("Genel", "General"), badge: updates.updateAvailable)
        }
        .padding(4)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func toolKey(_ page: AppPage, _ icon: String, _ title: String, badge: Bool = false) -> some View {
        let selected = navigation.section == page
        return Button { navigation.section = selected ? nil : page } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                    .frame(width: 20, height: 16)   // same box for every icon so the labels line up
                    .overlay(alignment: .topTrailing) {
                        if badge { Circle().fill(RoomTheme.accent).frame(width: 6, height: 6).offset(x: 3, y: -2) }
                    }
                Text(title).font(.system(size: 8.5, weight: .semibold)).lineLimit(1).fixedSize()
                    .frame(height: 11)
            }
            .foregroundStyle(selected ? Color.white : RemotePalette.engrave)
            .frame(maxWidth: .infinity).frame(height: 42)
            .background(selected ? RoomTheme.accent : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(RockerPressStyle())
        .help(title)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// An empty area that moves the window when dragged. Buttons on top keep their clicks; anywhere
/// else on the remote (or the drawer header) picks the whole window up.
struct WindowDragArea: View {
    @State private var start: (origin: NSPoint, pointer: CGPoint)?

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { _ in
                        // The event's absolute screen position doesn't depend on where the window
                        // already is, so moving the window can't feed back into the drag.
                        guard let window = WindowConfigurator.window,
                              let pointer = NSApp.currentEvent?.cgEvent?.location else { return }
                        if start == nil { start = (window.frame.origin, pointer) }
                        guard let start else { return }
                        window.setFrameOrigin(NSPoint(x: start.origin.x + pointer.x - start.pointer.x,
                                                      y: start.origin.y - (pointer.y - start.pointer.y)))
                    }
                    .onEnded { _ in start = nil }
            )
    }
}

/// Small, quiet window controls engraved into the remote's top edge.
struct WindowDot: View {
    let icon: String
    let label: String
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 7, weight: .heavy))
                .foregroundStyle(hovering ? Color.white.opacity(0.85) : Color.clear)
                .frame(width: 13, height: 13)
                .background(Circle().fill(Color.white.opacity(hovering ? 0.22 : 0.12)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}

// MARK: - Popovers

struct ConnectionPopover: View {
    @EnvironmentObject var tv: TVModel
    let openGuide: () -> Void
    @State private var showPair = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("TV bağlantısı", "TV connection")).font(.system(size: 13, weight: .semibold))
            if tv.toolsMissing {
                Text(L("Önce ADB ve scrcpy'yi kur:", "Install ADB and scrcpy first:")).font(.caption).foregroundStyle(.secondary)
                Text("brew install android-platform-tools scrcpy").font(.system(size: 11, design: .monospaced)).textSelection(.enabled)
                Button(L("Tekrar kontrol et", "Check again")) { tv.recheckTools(); Task { await tv.connect() } }
            }
            TextField(L("TV IP adresi", "TV IP address"), text: $tv.target)
                .textFieldStyle(.roundedBorder)
                .onSubmit { Task { await tv.connect() } }
            HStack {
                Button { Task { await tv.connect() } } label: { Text(L("Bağlan", "Connect")).frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                Button(L("Eşleştir…", "Pair…")) { showPair = true }
            }
            Text(L("TV ve Mac aynı ağda olmalı; TV'de USB / ağ hata ayıklama açık olmalı.", "The TV and Mac must share a network, with USB / network debugging on."))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack {
                Picker(L("Dil", "Language"), selection: $tv.lang) {
                    ForEach(Lang.allCases) { Text($0.label).tag($0) }
                }.labelsHidden().fixedSize()
                Spacer()
                Button(L("Hakkında", "About")) { openGuide() }.buttonStyle(.link)
            }
        }
        .padding(14)
        .frame(width: 280)
        .disabled(tv.managingApps)
        .sheet(isPresented: $showPair) { PairSheet() }
    }
}

struct TypePopover: View {
    @EnvironmentObject var tv: TVModel
    @State private var text = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("TV'ye yaz", "Type on your TV")).font(.system(size: 13, weight: .semibold))
            HStack(spacing: 6) {
                TextField(L("Arama veya mesaj…", "Search or message…"), text: $text)
                    .textFieldStyle(.roundedBorder).onSubmit(send)
                Button { tv.key("KEYCODE_DEL") } label: { Image(systemName: "delete.left") }
                    .help(L("TV'deki son karakteri sil", "Delete the last character on TV"))
            }
            Text(L("Enter ile gönderilir; TV'de seçili yazı alanına gider.", "Press Enter to send to the focused field on your TV."))
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(14).frame(width: 280)
    }
    private func send() {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        tv.sendText(text); text = ""
    }
}

// MARK: - Keys

struct RemoteKeyStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var accent = false
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .background(
                Circle().fill(LinearGradient(
                    colors: accent ? [RoomTheme.accent.opacity(pressed ? 0.75 : 1), RoomTheme.accent.opacity(0.8)]
                        : [RemotePalette.key.opacity(pressed ? 0.7 : 1), RemotePalette.keyDeep],
                    startPoint: .top, endPoint: .bottom))
            )
            .overlay(Circle().strokeBorder(Color.white.opacity(pressed ? 0.04 : 0.10), lineWidth: 1))
            .shadow(color: .black.opacity(pressed ? 0.1 : 0.45), radius: pressed ? 1 : 3, y: pressed ? 0 : 2)
            .scaleEffect(pressed && !reduceMotion ? 0.94 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: pressed)
    }
}

struct RemoteKey: View {
    let icon: String
    var tint: Color = RemotePalette.ink
    var size: CGFloat = 42
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(RemoteKeyStyle())
        .help(label)
        .accessibilityLabel(label)
    }
}

/// A slice of a ring, used for the four D-pad directions.
struct RingSegment: Shape {
    let start: Angle
    let end: Angle
    let innerRatio: CGFloat
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        var path = Path()
        path.addArc(center: center, radius: outer, startAngle: start, endAngle: end, clockwise: false)
        path.addArc(center: center, radius: outer * innerRatio, startAngle: end, endAngle: start, clockwise: true)
        path.closeSubpath()
        return path
    }
}

struct DPadRing: View {
    @EnvironmentObject var tv: TVModel
    private let diameter: CGFloat = 172
    private let inner: CGFloat = 0.5

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [RemotePalette.key, RemotePalette.keyDeep], startPoint: .top, endPoint: .bottom))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                .shadow(color: .black.opacity(0.45), radius: 5, y: 3)
            direction(-135, "chevron.up", "KEYCODE_DPAD_UP", .upArrow, L("Yukarı", "Up"), CGSize(width: 0, height: -1))
            direction(-45, "chevron.right", "KEYCODE_DPAD_RIGHT", .rightArrow, L("Sağ", "Right"), CGSize(width: 1, height: 0))
            direction(45, "chevron.down", "KEYCODE_DPAD_DOWN", .downArrow, L("Aşağı", "Down"), CGSize(width: 0, height: 1))
            direction(135, "chevron.left", "KEYCODE_DPAD_LEFT", .leftArrow, L("Sol", "Left"), CGSize(width: -1, height: 0))
            // Thin grooves between the directions.
            ForEach([45.0, 135, 225, 315], id: \.self) { angle in
                Rectangle().fill(Color.black.opacity(0.35)).frame(width: 1, height: diameter * (1 - inner) / 2)
                    .offset(y: -diameter * (1 + inner) / 4)
                    .rotationEffect(.degrees(angle))
                    .allowsHitTesting(false)
            }
            Button { tv.key("KEYCODE_DPAD_CENTER") } label: {
                Text("OK").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    .frame(width: diameter * inner - 14, height: diameter * inner - 14)
                    .contentShape(Circle())
            }
            .buttonStyle(RemoteKeyStyle(accent: true))
            .keyboardShortcut(.return, modifiers: [])
            .accessibilityLabel(L("Tamam", "OK"))
        }
        .frame(width: diameter, height: diameter)
    }

    private func direction(_ start: Double, _ icon: String, _ code: String, _ shortcut: KeyEquivalent,
                           _ label: String, _ offset: CGSize) -> some View {
        let segment = RingSegment(start: .degrees(start), end: .degrees(start + 90), innerRatio: inner)
        let distance = diameter * (1 + inner) / 4
        return Button { tv.key(code) } label: {
            ZStack {
                segment.fill(Color.clear)
                Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(RemotePalette.ink)
                    .offset(x: offset.width * distance, y: offset.height * distance)
            }
            .frame(width: diameter, height: diameter)
            .contentShape(segment)
        }
        .buttonStyle(SegmentPressStyle(segment: segment))
        .keyboardShortcut(shortcut, modifiers: [])
        .accessibilityLabel(label)
    }
}

/// Darkens just the pressed slice of the D-pad.
struct SegmentPressStyle: ButtonStyle {
    let segment: RingSegment
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(segment.fill(Color.black.opacity(configuration.isPressed ? 0.25 : 0)))
    }
}

/// A vertical rocker with + on top and − below, like the volume key on a real remote.
struct Rocker: View {
    @EnvironmentObject var tv: TVModel
    let title: String, up: String, down: String
    let upKey: KeyEquivalent, downKey: KeyEquivalent

    var body: some View {
        VStack(spacing: 0) {
            half("plus", code: up, key: upKey, label: title + " +")
            Text(title).font(.system(size: 8.5, weight: .bold)).tracking(1).foregroundStyle(RemotePalette.engrave)
                .padding(.vertical, 2)
            half("minus", code: down, key: downKey, label: title + " −")
        }
        .padding(.vertical, 4)
        .frame(width: 46)
        .background(Capsule().fill(LinearGradient(colors: [RemotePalette.key, RemotePalette.keyDeep], startPoint: .top, endPoint: .bottom)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
        .shadow(color: .black.opacity(0.45), radius: 3, y: 2)
    }

    private func half(_ icon: String, code: String, key: KeyEquivalent, label: String) -> some View {
        Button { tv.key(code) } label: {
            Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundStyle(RemotePalette.ink)
                .frame(width: 46, height: 40).contentShape(Rectangle())
        }
        .buttonStyle(RockerPressStyle())
        .keyboardShortcut(key, modifiers: [])
        .accessibilityLabel(label)
    }
}

struct RockerPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.5 : 1)
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}
