import SwiftUI

@main
struct ADBroomApp: App {
    @NSApplicationDelegateAdaptor(ADBroomAppDelegate.self) private var appDelegate
    @StateObject private var tv = TVModel()
    @StateObject private var updates = UpdateModel()
    @StateObject private var navigation = AppNavigation()

    var body: some Scene {
        // One window: the remote, with a drawer that slides out for Screen, Apps, Launcher, Packages and General.
        Window("ADBroom", id: "main") {
            RemoteWindow()
                .modifier(AppEnvironment(tv: tv, updates: updates, navigation: navigation))
                .preferredColorScheme(.dark)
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
                .id(tv.lang)  // re-render every text when the language changes
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands { AppCommands(updates: updates, navigation: navigation) }
    }
}

struct AppEnvironment: ViewModifier {
    let tv: TVModel
    let updates: UpdateModel
    let navigation: AppNavigation
    func body(content: Content) -> some View {
        content
            .environmentObject(tv)
            .environmentObject(updates)
            .environmentObject(navigation)
            .tint(RoomTheme.accent)
            .groupBoxStyle(RoomGroupBoxStyle())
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
    case screen, apps, launcher, packages, general
    var id: String { rawValue }
    var title: String {
        switch self {
        case .screen: L("Ekran", "Screen")
        case .apps: L("Uygulamalar", "Apps")
        case .launcher: "Launcher"
        case .packages: L("Paketler", "Packages")
        case .general: L("Genel", "General")
        }
    }
    var icon: String {
        switch self {
        case .screen: "tv"
        case .apps: "square.grid.2x2"
        case .launcher: "house.fill"
        case .packages: "shippingbox"
        case .general: "gearshape.2"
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
                step(4, L("Kumandanın üstündeki ekrana dokun, IP'yi yaz ve **Bağlan**'a bas. TV'de çıkan \"hata ayıklamaya izin ver\" sorusunu **Her zaman izin ver** işaretleyerek onayla.",
                          "Tap the display at the top of the remote, type the IP and press **Connect**. On the TV, accept the \"Allow debugging?\" prompt and tick **Always allow**."))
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
