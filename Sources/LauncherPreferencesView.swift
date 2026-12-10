import SwiftUI

// Launcher preferences use custom rows instead of a grouped Form: the native Form sized
// itself past the window height inside a sheet and broke the layout.

/// A titled group of setting rows inside one surface, separated by hairlines.
struct RoomSettingsGroup<Content: View>: View {
    let title: String
    let content: Content
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title; self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).padding(.leading, 4)
            VStack(spacing: 0) { content }
                .padding(.horizontal, 12)
                .roomSurface()
        }
    }
}

/// One row: label on the left, control on the right, hairline below (except the last row).
struct RoomSettingRow<Control: View>: View {
    let title: String
    var last = false
    let control: Control
    init(_ title: String, last: Bool = false, @ViewBuilder control: () -> Control) {
        self.title = title; self.last = last; self.control = control()
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(title).font(.system(size: 12.5))
                Spacer(minLength: 12)
                control
            }
            .frame(minHeight: 34)
            if !last { Divider().opacity(0.6) }
        }
    }
}

struct RoomSwitch: View {
    let title: String
    @Binding var isOn: Bool
    var last = false
    var body: some View {
        RoomSettingRow(title, last: last) {
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(.switch).controlSize(.mini).tint(RoomTheme.accent)
        }
    }
}

/// Compact segmented choice built from plain buttons, so it sizes to its content.
struct RoomSegments<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(Value, String)]
    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, title in
                let on = selection == value
                Button { selection = value } label: {
                    Text(title).font(.system(size: 11.5, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? Color.white : Color.primary)
                        .padding(.horizontal, 9).frame(height: 22)
                        .background(on ? RoomTheme.accent : Color.clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .contentShape(Rectangle())
                }.buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(2)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// Header + scrolling body + footer, sized to stay inside the main window.
struct RoomSheet<Content: View>: View {
    let title: String
    let subtitle: String
    var width: CGFloat = 520
    var height: CGFloat = 560
    let content: Content
    @Environment(\.dismiss) private var dismiss
    init(_ title: String, subtitle: String, width: CGFloat = 520, height: CGFloat = 560, @ViewBuilder content: () -> Content) {
        self.title = title; self.subtitle = subtitle; self.width = width; self.height = height; self.content = content()
    }
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15, weight: .semibold))
                Text(subtitle).font(.system(size: 11.5)).foregroundStyle(.secondary).lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content }
                    .padding(20)
            }
            Divider()
            HStack {
                Text(L("Değişiklikler taslakta kalır; TV'ye kaydet ile uygulanır.", "Changes stay in your draft; apply with Save to TV."))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                Button(L("Tamam", "Done")) { dismiss() }
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        }
        .frame(width: width, height: height)
        .background(RoomTheme.canvas)
    }
}

struct LauncherPreferencesView: View {
    @Binding var configuration: LauncherConfiguration

    var body: some View {
        RoomSheet(L("Görünüm ve modüller", "Appearance & modules"),
                  subtitle: L("Ana ekranını sana göre ayarla.", "Make your home screen feel like yours."),
                  width: 540, height: 580) {
            RoomSettingsGroup(L("Ana ekran", "Home screen")) {
                RoomSettingRow(L("Profil adı", "Profile name")) {
                    TextField("", text: $configuration.profileName).textFieldStyle(.roundedBorder).controlSize(.small).frame(width: 200)
                }
                RoomSettingRow(L("Düzen", "Layout")) {
                    RoomSegments(selection: $configuration.layout, options: [("grid", L("Izgara", "Grid")), ("row", L("Yatay sıra", "Row"))])
                }
                RoomSettingRow(L("Sütun", "Columns")) {
                    RoomSegments(selection: $configuration.columns, options: (4...8).map { ($0, "\($0)") })
                }
                RoomSettingRow(L("Kart", "Cards")) {
                    RoomSegments(selection: $configuration.cardStyle, options: [("icon", L("İkon", "Icon")), ("banner", L("TV görseli", "Banner"))])
                }
                RoomSettingRow(L("Dil", "Language"), last: true) {
                    RoomSegments(selection: $configuration.language, options: [("system", L("TV dili", "TV")), ("tr", "Türkçe"), ("en", "English")])
                }
            }
            RoomSettingsGroup(L("Görünüm", "Appearance")) {
                RoomSettingRow(L("Arka plan", "Background")) {
                    RoomSegments(selection: $configuration.theme, options: [("midnight", L("Gece", "Midnight")), ("forest", L("Orman", "Forest")), ("warm", L("Sıcak", "Warm"))])
                }
                RoomSettingRow(L("Vurgu", "Accent")) {
                    RoomSegments(selection: $configuration.accent, options: [("sage", L("Adaçayı", "Sage")), ("blue", L("Mavi", "Blue")), ("amber", L("Kehribar", "Amber"))])
                }
                RoomSwitch(title: L("Uygulama adlarını göster", "Show app names"), isOn: $configuration.showLabels)
                RoomSwitch(title: L("Son odaklanan uygulamayı hatırla", "Remember focused app"), isOn: $configuration.rememberFocus)
                RoomSwitch(title: L("Telefon / sideload uygulamaları", "Phone / sideloaded apps"), isOn: $configuration.showSideloaded, last: true)
            }
            RoomSettingsGroup(L("Modüller", "Modules")) {
                RoomSwitch(title: L("Favori rafı", "Favorites shelf"), isOn: $configuration.showFavorites)
                RoomSwitch(title: L("Saat", "Clock"), isOn: $configuration.showClock)
                RoomSwitch(title: L("24 saat biçimi", "24-hour clock"), isOn: $configuration.use24Hour)
                RoomSwitch(title: L("Tarih", "Date"), isOn: $configuration.showDate)
                RoomSwitch(title: L("Ağ durumu", "Network status"), isOn: $configuration.showNetwork)
                RoomSwitch(title: L("Canlı TV / HDMI girişleri", "Live TV / HDMI inputs"), isOn: $configuration.showInputs)
                RoomSwitch(title: L("Bağlı olmayan HDMI girişlerini gizle", "Hide disconnected HDMI inputs"), isOn: $configuration.hideDisconnectedInputs)
                RoomSwitch(title: L("Son medya", "Last media"), isOn: $configuration.showMedia, last: true)
            }
            Text(L("Medya için bildirim erişimini TV'de kendin açmalısın. Duvar kâğıdı ve ebeveyn PIN'i TV'nin Launcher ayarlarından yönetilir.",
                   "Enable notification access on the TV for media. Manage custom wallpaper and parental PIN in the TV's Launcher settings."))
                .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct LauncherAppPreferencesView: View {
    let app: LauncherApp
    @Binding var configuration: LauncherConfiguration

    var body: some View {
        RoomSheet(app.label, subtitle: app.package, width: 460, height: 380) {
            RoomSettingsGroup(L("Kişiselleştir", "Personalize")) {
                RoomSettingRow(L("Görünen ad", "Display name")) {
                    TextField(app.label, text: Binding(
                        get: { configuration.labels[app.package] ?? "" },
                        set: { configuration.labels[app.package] = $0.isEmpty ? nil : $0 }))
                        .textFieldStyle(.roundedBorder).controlSize(.small).frame(width: 190)
                }
                RoomSettingRow(L("Koleksiyon", "Collection"), last: true) {
                    TextField(L("Yok", "None"), text: Binding(
                        get: { configuration.groups[app.package] ?? "" },
                        set: { configuration.groups[app.package] = $0.isEmpty ? nil : $0 }))
                        .textFieldStyle(.roundedBorder).controlSize(.small).frame(width: 190)
                }
            }
            RoomSettingsGroup(L("Ana ekranda", "On the home screen")) {
                RoomSwitch(title: L("Favorilere ekle", "Add to favorites"), isOn: Binding(
                    get: { configuration.favorites.contains(app.package) },
                    set: { if $0 != configuration.favorites.contains(app.package) { configuration.toggle(app.package, favorite: true) } }))
                RoomSwitch(title: L("Uygulamayı gizle", "Hide app"), isOn: Binding(
                    get: { configuration.hidden.contains(app.package) },
                    set: { if $0 != configuration.hidden.contains(app.package) { configuration.toggle(app.package, favorite: false) } }), last: true)
            }
            Text(L("Boş bırakılan alan özgün adı kullanır. Gizlemek uygulamayı TV'den silmez.", "Empty fields keep the original. Hiding does not uninstall the app."))
                .font(.system(size: 11)).foregroundStyle(.secondary)
        }
    }
}
