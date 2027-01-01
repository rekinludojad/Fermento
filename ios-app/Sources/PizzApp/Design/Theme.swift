import SwiftUI

enum Palette {
    static let ovenBlack = Color.black                                       // OLED black
    static let charcoal = Color(red: 0.078, green: 0.071, blue: 0.063)       // #141210
    static let stone = Color(red: 0.090, green: 0.078, blue: 0.071)          // #171412
    static let terracotta = Color(red: 0.851, green: 0.365, blue: 0.224)     // #D95D39
    static let terracottaHot = Color(red: 0.910, green: 0.435, blue: 0.227)  // #E86F3A
    static let warmBorder = Color(red: 0.227, green: 0.192, blue: 0.169)     // #3A312B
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
