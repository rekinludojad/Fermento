import SwiftUI

enum Palette {
    static let ovenBlack = Color(red: 0.043, green: 0.039, blue: 0.035)      // #0B0A09
    static let charcoal = Color(red: 0.078, green: 0.071, blue: 0.063)       // #141210
    static let stone = Color(red: 0.114, green: 0.102, blue: 0.090)          // #1D1A17
    static let terracotta = Color(red: 0.851, green: 0.365, blue: 0.224)     // #D95D39
    static let ember = Color(red: 0.949, green: 0.624, blue: 0.220)          // #F29F38
    static let flourCream = Color(red: 0.969, green: 0.953, blue: 0.925)     // #F7F3EC
    static let stoneText = Color(red: 0.651, green: 0.616, blue: 0.576)      // #A69D93
    static let olive = Color(red: 0.620, green: 0.690, blue: 0.510)
    static let wheat = Color(red: 0.831, green: 0.722, blue: 0.545)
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
        cardStroke: Color(red: 0.85, green: 0.72, blue: 0.55).opacity(0.14),
        text: Palette.flourCream,
        secondary: Palette.stoneText,
        accent: Palette.terracotta,
        ember: Palette.ember,
        olive: Palette.olive,
        heroStart: Color(red: 0.55, green: 0.24, blue: 0.14),
        heroEnd: Color(red: 0.28, green: 0.12, blue: 0.08)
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
