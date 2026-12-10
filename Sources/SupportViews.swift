import SwiftUI

enum ADBroomLinks {
    static let site = URL(string: "https://adbroom.sungur.dev")!
    static let source = URL(string: "https://github.com/tahsingibi/adbroom")!
    static let author = URL(string: "https://sungur.dev")!
    static let x = URL(string: "https://x.com/tahsingibi")!
    static let coffee = URL(string: "https://buymeacoffee.com/tahsingibi")!
}

/// Buy Me a Coffee's own yellow capsule. The brand colour is kept on purpose:
/// people recognise it from other sites and know what it opens.
struct CoffeeButton: View {
    var compact = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button { openURL(ADBroomLinks.coffee) } label: {
            Label(L("Bana bir kahve ısmarla", "Buy me a coffee"), systemImage: "cup.and.saucer.fill")
                .font(.system(size: compact ? 12 : 13, weight: .semibold))
                .padding(.horizontal, compact ? 12 : 16)
                .padding(.vertical, compact ? 6 : 8)
                .background(RoomTheme.coffee, in: Capsule())
                .foregroundStyle(.black)
                .contentShape(Capsule())
                .fixedSize()
        }
        .buttonStyle(.plain)
        .help("buymeacoffee.com/tahsingibi")
        .accessibilityHint(L("Tarayıcıda Buy Me a Coffee sayfasını açar", "Opens the Buy Me a Coffee page in your browser"))
    }
}

/// The support strip on the About card: a warm yellow glow, a short note and the coffee button.
struct SupportCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color(red: 0.79, green: 0.66, blue: 0))
                .frame(width: 34, height: 34)
                .background(RoomTheme.coffee.opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(L("ADBroom ücretsiz ve açık kaynak.", "ADBroom is free and open source."))
                    .font(.system(size: 13, weight: .semibold))
                Text(L("Kendi TV'm için yaptım. İşine yarıyorsa bir kahveyle destek olabilirsin; geliştirmeye devam etmemin yakıtı bu.",
                       "I built it for my own TV. If it helps you too, you can support it with a coffee; that's what keeps it going."))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                CoffeeButton(compact: true).padding(.top, 8)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(RadialGradient(colors: [RoomTheme.coffee.opacity(0.12), .clear],
                                     center: .topLeading, startRadius: 0, endRadius: 320)))
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.primary.opacity(0.03)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }
}

/// Site, source, developer and X, separated by dots.
struct LinkRow: View {
    var body: some View {
        HStack(spacing: 10) {
            Link("adbroom.sungur.dev", destination: ADBroomLinks.site)
            dot
            Link("GitHub", destination: ADBroomLinks.source)
            dot
            Link("sungur.dev", destination: ADBroomLinks.author)
            dot
            Link("@tahsingibi", destination: ADBroomLinks.x)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
    }
    private var dot: some View { Text("·").foregroundStyle(.tertiary) }
}
