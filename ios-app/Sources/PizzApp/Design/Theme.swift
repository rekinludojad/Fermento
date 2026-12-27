import SwiftUI

enum Palette {
    static let flour = Color(red: 0.957, green: 0.929, blue: 0.890)
    static let parchment = Color(red: 0.925, green: 0.878, blue: 0.812)
    static let wheat = Color(red: 0.831, green: 0.722, blue: 0.545)
    static let terracotta = Color(red: 0.769, green: 0.361, blue: 0.243)
    static let terracottaDeep = Color(red: 0.620, green: 0.255, blue: 0.165)
    static let espresso = Color(red: 0.173, green: 0.129, blue: 0.094)
    static let espressoSoft = Color(red: 0.275, green: 0.208, blue: 0.157)
    static let olive = Color(red: 0.361, green: 0.420, blue: 0.290)
    static let oliveSoft = Color(red: 0.478, green: 0.545, blue: 0.384)
    static let cream = Color(red: 0.988, green: 0.973, blue: 0.949)
    static let ink = Color(red: 0.145, green: 0.110, blue: 0.086)
}

struct AppTheme {
    var background: Color
    var card: Color
    var cardStroke: Color
    var text: Color
    var secondary: Color
    var accent: Color
    var olive: Color
    var heroStart: Color
    var heroEnd: Color

    static func resolve(_ scheme: ColorScheme) -> AppTheme {
        if scheme == .dark {
            return AppTheme(
                background: Color(red: 0.102, green: 0.078, blue: 0.059),
                card: Color(red: 0.165, green: 0.125, blue: 0.094),
                cardStroke: Color.white.opacity(0.08),
                text: Color(red: 0.965, green: 0.937, blue: 0.894),
                secondary: Color(red: 0.745, green: 0.675, blue: 0.588),
                accent: Color(red: 0.886, green: 0.478, blue: 0.345),
                olive: Color(red: 0.620, green: 0.690, blue: 0.510),
                heroStart: Color(red: 0.420, green: 0.196, blue: 0.125),
                heroEnd: Color(red: 0.275, green: 0.145, blue: 0.094)
            )
        }
        return AppTheme(
            background: Palette.flour,
            card: Palette.cream,
            cardStroke: Palette.espresso.opacity(0.08),
            text: Palette.ink,
            secondary: Palette.espressoSoft.opacity(0.72),
            accent: Palette.terracotta,
            olive: Palette.olive,
            heroStart: Palette.terracotta,
            heroEnd: Palette.terracottaDeep
        )
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = AppTheme.resolve(.light)
}

extension EnvironmentValues {
    var pizzTheme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

struct ThemeProvider<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .environment(\.pizzTheme, AppTheme.resolve(scheme))
            .tint(AppTheme.resolve(scheme).accent)
    }
}
