import SwiftUI

@main
struct ADBroomApp: App {
    @NSApplicationDelegateAdaptor(ADBroomAppDelegate.self) private var appDelegate
    @StateObject private var tv = TVModel()
    @StateObject private var updates = UpdateModel()
    @StateObject private var navigation = AppNavigation()
    @AppStorage("appearance") private var appearance = "system"

    var body: some Scene {
        Window("ADBroom", id: "main") {
            ContentView()
                .environmentObject(tv)
                .environmentObject(updates)
                .environmentObject(navigation)
                .tint(RoomTheme.accent)
                .groupBoxStyle(RoomGroupBoxStyle())
                .controlSize(.regular)
                .preferredColorScheme(appearance == "light" ? .light : appearance == "dark" ? .dark : nil)
                .task {
                    await Task.yield()
                    await tv.connectSavedTargetIfNeeded()
                }
                .task {
                    await Task.yield()
                    await updates.checkIfDue()
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await updates.checkIfDue() }
                }
                .frame(minWidth: 860, minHeight: 580)
                .id(tv.lang)  // re-render every text when the language changes
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1040, height: 720)
        .windowToolbarStyle(.unified)
        .commands { AppCommands(updates: updates, navigation: navigation) }
    }
}

final class ADBroomAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Load this bundle's artwork directly: NSWorkspace/Dock may still have
        // the previous icon cached after an in-place development update.
        guard let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String,
              let resources = Bundle.main.resourceURL,
              let icon = NSImage(contentsOf: resources.appendingPathComponent(name)) else { return }
        NSApplication.shared.applicationIconImage = icon
    }
}

enum AppPage: String, CaseIterable, Identifiable {
    case remote, screen, apps, launcher, packages, general
    var id: String { rawValue }
    var title: String {
        switch self {
        case .remote: L("Kumanda", "Remote")
        case .screen: L("Ekran", "Screen")
        case .apps: L("Uygulamalar", "Apps")
        case .launcher: "Launcher"
        case .packages: L("Paketler", "Packages")
        case .general: L("Genel", "General")
        }
    }
    var icon: String {
        switch self {
        case .remote: "av.remote"
        case .screen: "tv"
        case .apps: "square.grid.2x2"
        case .launcher: "house.fill"
        case .packages: "shippingbox"
        case .general: "gearshape.2"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var tv: TVModel
    @EnvironmentObject var updates: UpdateModel
    @EnvironmentObject var navigation: AppNavigation

    @State private var sidebarVisible = true

    var body: some View {
        // A fixed column inside finite window bounds: NavigationSplitView/safe-area insets left the
        // sidebar blank while the launcher loaded (see CHANGELOG 1.1.0), so the split is drawn by hand.
        GeometryReader { bounds in
            HStack(spacing: 0) {
                if sidebarVisible {
                    sidebar.frame(width: 212)
                    Divider()
                }
                detail.frame(maxWidth: .infinity, maxHeight: .infinity).background(RoomTheme.canvas)
            }
            .frame(width: bounds.size.width, height: bounds.size.height)
        }
        .navigationTitle((navigation.section ?? .remote).title)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button { sidebarVisible.toggle() } label: { Image(systemName: "sidebar.left") }
                    .accessibilityLabel(sidebarVisible ? L("Kenar çubuğunu gizle", "Hide sidebar") : L("Kenar çubuğunu göster", "Show sidebar"))
                    .help(sidebarVisible ? L("Kenar çubuğunu gizle", "Hide sidebar") : L("Kenar çubuğunu göster", "Show sidebar"))
            }
            ToolbarItem(placement: .primaryAction) { ConnectionPill() }
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(nsImage: RoomArtwork.icon).resizable().interpolation(.high).frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text("ADBroom").font(.system(size: 13, weight: .semibold))
                    Text(L("Android TV çalışma alanı", "Android TV workspace")).font(.system(size: 10.5)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }.padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    sectionTitle(L("Çalışma alanı", "Workspace"))
                    ForEach(AppPage.allCases.filter { $0 != .general }) { row($0) }
                    sectionTitle(L("Uygulama", "App")).padding(.top, 12)
                    row(.general)
                }.padding(.horizontal, 10)
            }
            SidebarFooter().padding(10).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity)
        .background(.regularMaterial)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary)
            .padding(.horizontal, 10).padding(.bottom, 4)
    }

    private func row(_ page: AppPage) -> some View {
        let selected = navigation.section == page
        return Button { navigation.section = page } label: {
            HStack(spacing: 9) {
                Image(systemName: page.icon).font(.system(size: 13, weight: .medium)).frame(width: 18)
                    .foregroundStyle(selected ? Color.white : RoomTheme.accent)
                Text(page.title).font(.system(size: 13, weight: selected ? .semibold : .regular))
                Spacer(minLength: 0)
                if page == .general && updates.updateAvailable {
                    Circle().fill(selected ? Color.white : RoomTheme.accent).frame(width: 7, height: 7)
                        .accessibilityLabel(L("Güncelleme var", "Update available"))
                }
            }
            .foregroundStyle(selected ? Color.white : Color.primary)
            .padding(.horizontal, 9).padding(.vertical, 6)
            .background(selected ? RoomTheme.accent : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var detail: some View {
        VStack(spacing: 0) {
            if updates.updateAvailable && navigation.section != .general {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.down.circle.fill").foregroundStyle(RoomTheme.accent)
                    Text(L("Yeni ADBroom sürümü hazır: \(updates.release?.tagName ?? "")", "ADBroom update available: \(updates.release?.tagName ?? "")"))
                        .font(.callout)
                    Spacer()
                    Button(L("Görüntüle", "View update")) { navigation.section = .general }.controlSize(.small)
                }
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(RoomTheme.accent.opacity(0.08))
                Divider()
            }
            Group {
                if navigation.section == .general {
                    GeneralView()
                } else if tv.toolsMissing {
                    SetupView()
                } else if !tv.connected {
                    ConnectHelpView()
                } else {
                    switch navigation.section ?? .remote {
                    case .remote: RemoteView()
                    case .screen: ScreenView()
                    case .apps: AppsView()
                    case .launcher: LauncherView().id(tv.serial)
                    case .packages: PackagesView()
                    case .general: GeneralView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !tv.lastMessage.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill").foregroundStyle(RoomTheme.accent)
                    Text(tv.lastMessage).lineLimit(3)
                    Spacer(minLength: 0)
                    Button { tv.lastMessage = "" } label: { Image(systemName: "xmark") }.buttonStyle(.plain)
                        .help(L("Bildirimi kapat", "Dismiss message"))
                }
                .font(.callout).foregroundStyle(.secondary)
                .textSelection(.enabled)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(RoomTheme.line))
                .padding(.horizontal, 16).padding(.bottom, 14)
            }
        }
    }
}

// MARK: - Connection state

extension ConnState {
    var color: Color {
        switch self {
        case .connected: .green
        case .connecting, .unauthorized: .orange
        default: .secondary
        }
    }
}

extension TVModel {
    var statusText: String {
        switch state {
        case .idle: L("Bağlı değil", "Not connected")
        case .connecting: L("Bağlanıyor…", "Connecting…")
        case .connected: device.title.isEmpty ? L("Bağlı", "Connected") : device.title
        case .unauthorized: L("TV'de izin bekleniyor", "Waiting for approval on TV")
        case .offline: L("Bağlantı yok", "Offline")
        }
    }
}

/// Toolbar capsule that always shows which TV the window is talking to.
struct ConnectionPill: View {
    @EnvironmentObject var tv: TVModel
    var body: some View {
        HStack(spacing: 7) {
            Circle().fill(tv.state.color).frame(width: 7, height: 7)
                .shadow(color: tv.connected ? .green.opacity(0.6) : .clear, radius: 3)
            Text(tv.statusText).font(.system(size: 12, weight: .medium)).lineLimit(1)
        }
        .padding(.horizontal, 10).padding(.vertical, 4)
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Sidebar footer: connection + language

struct SidebarFooter: View {
    @EnvironmentObject var tv: TVModel
    @State private var showPair = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                RoomGlyph(icon: "tv", color: tv.connected ? .green : .secondary, size: 22)
                VStack(alignment: .leading, spacing: 0) {
                    Text(tv.statusText).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                    if tv.connected && !tv.target.isEmpty {
                        Text(tv.target).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            TextField(L("TV IP adresi", "TV IP address"), text: $tv.target)
                .textFieldStyle(.roundedBorder)
                .onSubmit { Task { await tv.connect() } }
                .disabled(tv.managingApps)
            HStack(spacing: 6) {
                Button { Task { await tv.connect() } } label: { Text(L("Bağlan", "Connect")).frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
                Button { showPair = true } label: { Image(systemName: "link") }.help(L("TV eşleştir", "Pair a TV"))
                Menu {
                    Picker(selection: $tv.lang) {
                        ForEach(Lang.allCases) { Text($0.label).tag($0) }
                    } label: { Text(L("Dil", "Language")) }
                        .pickerStyle(.inline)
                } label: { Image(systemName: "globe") }
                    .menuIndicator(.hidden).fixedSize()
                    .help(L("Dil", "Language"))
            }
            .controlSize(.small)
            .disabled(tv.managingApps)
        }
        .padding(10)
        .background(.background.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(RoomTheme.line))
        .sheet(isPresented: $showPair) { PairSheet() }
    }
}

struct PairSheet: View {
    @EnvironmentObject var tv: TVModel
    @Environment(\.dismiss) private var dismiss
    @State private var hostPort = ""
    @State private var code = ""
    @State private var working = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RoomHeader(title: L("TV ile eşleştir", "Pair your TV"), subtitle: L("TV ekranındaki bağlantı bilgilerini gir.", "Enter the pairing details shown on your TV."), eyebrow: L("BAĞLANTI", "CONNECTION"))
            Text(L("""
                Yalnızca TV eşleştirme kodu istiyorsa gerekir (çoğu Android 11+ / Google TV).
                TV'de: Ayarlar → Sistem → Geliştirici seçenekleri → Kablosuz hata ayıklama → "Cihazı eşleştirme koduyla eşle". Ekranda görünen IP:bağlantı noktası ve 6 haneli kodu gir.
                """, """
                Only needed if the TV asks for a pairing code (most Android 11+ / Google TV).
                On the TV: Settings → System → Developer options → Wireless debugging → "Pair device with pairing code". Enter the IP:port and 6-digit code shown.
                """))
                .font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 7) {
                Text(L("Eşleştirme adresi", "Pairing address")).font(.caption.weight(.semibold))
                TextField("192.168.1.20:37215", text: $hostPort).textFieldStyle(.roundedBorder)
            }.padding(.top, 8)
            VStack(alignment: .leading, spacing: 7) {
                Text(L("6 haneli eşleştirme kodu", "6-digit pairing code")).font(.caption.weight(.semibold))
                TextField("000000", text: $code).textFieldStyle(.roundedBorder)
            }
            HStack {
                Spacer()
                Button(L("İptal", "Cancel")) { dismiss() }
                Button(L("Eşleştir", "Pair")) {
                    working = true
                    Task {
                        let ok = await tv.pair(hostPort: hostPort, code: code)
                        working = false
                        if ok { dismiss() }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(hostPort.isEmpty || code.isEmpty || working)
            }
        }
        .padding(22)
        .frame(width: 480).background(RoomTheme.canvas)
    }
}

// MARK: - Onboarding

struct SetupView: View {
    @EnvironmentObject var tv: TVModel
    private let command = "brew install android-platform-tools scrcpy"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                RoomHeader(title: L("İlk bağlantıya hazır ol.", "Get ready to connect."), subtitle: L("TV kontrolü için iki küçük araç gerekiyor.", "Two small tools bring your TV controls to life."), eyebrow: L("KURULUM", "SETUP"))
                RoomCard(L("Gerekli araçları kur", "Install the essentials"), icon: "wrench.and.screwdriver") {
                    Text(L("ADB, TV bağlantısını; scrcpy, sesli ekran izlemeyi sağlar. İkisini Homebrew ile kurabilirsin.", "ADB connects your TV; scrcpy handles screen and audio viewing. Install both with Homebrew.")).foregroundStyle(.secondary)
                    HStack {
                        Text(command).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                        Spacer(minLength: 8)
                        Button { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(command, forType: .string) } label: { Label(L("Kopyala", "Copy"), systemImage: "doc.on.doc") }
                    }.padding(14).background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                    Link(L("Homebrew kurulum rehberi", "Homebrew installation guide"), destination: URL(string: "https://brew.sh")!)
                    Divider()
                    Button { tv.recheckTools(); Task { await tv.connect() } } label: { Label(L("Kurulumu kontrol et", "Check installation"), systemImage: "arrow.clockwise") }.buttonStyle(.borderedProminent)
                }
            }.roomPage()
        }
    }
}

struct ConnectHelpView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                RoomHeader(title: L("TV'ni çalışma alanına ekle.", "Bring your TV into your workspace."), subtitle: L("Aynı ağda, birkaç adımda bağlan.", "Connect on the same network in a few steps."), eyebrow: L("HOŞ GELDİN", "WELCOME"))
                step(1, L("TV'de **Ayarlar → Cihaz Tercihleri → Hakkında**'ya gir ve **Derleme / Build** satırına 7 kez bas. \"Artık geliştiricisiniz\" mesajı çıkar.",
                          "On the TV open **Settings → Device Preferences → About** and press **Build** 7 times until \"You are now a developer\"."))
                step(2, L("**Geliştirici seçenekleri**'nde **USB hata ayıklama**'yı (bazı TV'lerde **Ağ üzerinden hata ayıklama / Kablosuz hata ayıklama**) aç.",
                          "In **Developer options**, turn on **USB debugging** (on some TVs **Network debugging / Wireless debugging**)."))
                step(3, L("TV'nin IP adresini bul: **Ayarlar → Ağ ve İnternet →** bağlı ağın ayrıntıları. Mac ile TV aynı ağda olmalı.",
                          "Find the TV's IP: **Settings → Network & Internet →** your network's details. The Mac and TV must be on the same network."))
                step(4, L("IP'yi sol alttaki kutuya yaz ve **Bağlan**'a bas. TV'de çıkan \"hata ayıklamaya izin ver\" sorusunu **Her zaman izin ver** işaretleyerek onayla.",
                          "Type the IP in the box at the bottom left and press **Connect**. On the TV, accept the \"Allow debugging?\" prompt and tick **Always allow**."))
                step(5, L("TV eşleştirme kodu istiyorsa (Android 11+ Kablosuz hata ayıklama) önce **Eşleştir…**'i kullan, sonra TV'de görünen **IP:bağlantı noktası** ile bağlan.",
                          "If the TV asks for a pairing code (Android 11+ Wireless debugging), use **Pair…** first, then connect with the **IP:port** shown on the TV."))
            }
            .frame(maxWidth: 680, alignment: .leading)
            .roomPage()
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)").font(.system(size: 12, weight: .bold)).foregroundStyle(RoomTheme.accent)
                .frame(width: 24, height: 24)
                .background(Circle().fill(RoomTheme.accent.opacity(0.14)))
            Text(.init(text)).font(.callout).fixedSize(horizontal: false, vertical: true)
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading).roomSurface()
    }
}
