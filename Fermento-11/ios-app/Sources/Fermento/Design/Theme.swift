import SwiftUI

enum Palette {
    static let ovenBlack = Color(red: 0.03, green: 0.045, blue: 0.10)                                      // OLED black
    static let charcoal = Color(red: 0.06, green: 0.08, blue: 0.15)
    static let stone = Color(red: 0.09, green: 0.12, blue: 0.22)
    static let terracotta = Color(red: 0.93, green: 0.27, blue: 0.24)
    static let terracottaHot = Color(red: 1.0, green: 0.39, blue: 0.33)
    static let warmBorder = Color(red: 0.20, green: 0.25, blue: 0.40)
    static let ember = Color(red: 1.0, green: 0.76, blue: 0.36)
    static let flourCream = Color(red: 0.97, green: 0.95, blue: 0.90)
    static let stoneText = Color(red: 0.65, green: 0.70, blue: 0.82)
    static let olive = Color(red: 0.45, green: 0.81, blue: 0.58)
    static let wheat = Color(red: 0.93, green: 0.84, blue: 0.64)
}

struct AppTheme {
    var background: Color
    var card: Color
    var cardStroke: Color
    var text: Color
    var secondary: Color
    var accent: Color
    var ember: Color
    var olive: Color
    var heroStart: Color
    var heroEnd: Color

    static let dark = AppTheme(
        background: Palette.ovenBlack,
        card: Palette.stone,
        cardStroke: Color.white.opacity(0.10),
        text: Palette.flourCream,
        secondary: Palette.stoneText,
        accent: Palette.terracotta,
        ember: Palette.ember,
        olive: Palette.olive,
        heroStart: Color(red: 0.55, green: 0.24, blue: 0.14),
        heroEnd: Color(red: 0.28, green: 0.12, blue: 0.08)
    )

    static let light = AppTheme(
        background: Color(red: 0.965, green: 0.945, blue: 0.910),
        card: Color(red: 0.992, green: 0.980, blue: 0.960),
        cardStroke: Color(red: 0.45, green: 0.32, blue: 0.22).opacity(0.16),
        text: Color(red: 0.145, green: 0.110, blue: 0.085),
        secondary: Color(red: 0.420, green: 0.360, blue: 0.310),
        accent: Palette.terracotta,
        ember: Color(red: 0.720, green: 0.420, blue: 0.120),
        olive: Color(red: 0.360, green: 0.460, blue: 0.250),
        heroStart: Color(red: 0.62, green: 0.28, blue: 0.16),
        heroEnd: Color(red: 0.38, green: 0.16, blue: 0.10)
    )

    static func resolve(_ scheme: ColorScheme) -> AppTheme {
        .dark
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = AppTheme.dark
}

extension EnvironmentValues {
    var pizzTheme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

struct ThemeProvider<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .environment(\.pizzTheme, AppTheme.dark)
            .tint(AppTheme.dark.accent)
            .preferredColorScheme(.dark)
    }
}
