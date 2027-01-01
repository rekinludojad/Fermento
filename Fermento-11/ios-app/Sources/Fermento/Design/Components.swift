import SwiftUI

struct ScreenBackground: View {
    var body: some View {
        MeshGradient(width: 2, height: 3,
            points: [[0, 0], [1, 0], [0, 0.4], [1, 0.55], [0, 1], [1, 1]],
            colors: [Color(red: 0.10, green: 0.16, blue: 0.38), Color(red: 0.30, green: 0.08, blue: 0.16),
                     Palette.ovenBlack, Palette.charcoal, Palette.ovenBlack, Palette.ovenBlack])
        .ignoresSafeArea()
    }
}

extension View {
    @ViewBuilder func fermentoGlass(_ radius: CGFloat = 22) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(iOS 26.0, *) {
            background(Palette.stone.opacity(0.45), in: shape).glassEffect(.regular, in: shape)
        } else {
            background(Palette.stone.opacity(0.9), in: shape)
        }
    }
}

struct ArtisanCard<Content: View>: View {
    @Environment(\.pizzTheme) private var theme
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fermentoGlass()
            .modifier(AppearMotion())
    }
}

struct SectionLabel: View {
    @Environment(\.pizzTheme) private var theme
    let text: String

    private var icon: String {
        let map = ["wsad": "circle.grid.3x3.fill", "mąk": "leaf.fill", "receptur": "book.closed.fill",
                   "plan": "clock.fill", "narzędzia": "wrench.and.screwdriver.fill", "partie": "flame.fill",
                   "ustaw": "gearshape.fill", "piec": "flame.fill"]
        return map.first { text.localizedCaseInsensitiveContains($0.key) }?.value ?? "sparkle"
    }

    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(LinearGradient(colors: [theme.ember, theme.accent], startPoint: .top, endPoint: .bottom))
                .frame(width: 5, height: 22)
            Image(systemName: icon).foregroundStyle(theme.ember)
            Text(text)
                .font(.system(.title3, design: .serif, weight: .bold))
                .foregroundStyle(theme.text)
        }
    }
}

struct PrimaryButton: View {
    @Environment(\.pizzTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.confirm()
            action()
        } label: {
            HStack(spacing: 10) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(theme.accent, in: Capsule())
            .foregroundStyle(.white)
        }
        .buttonStyle(PressStyle())
        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: title)
    }
}

struct MetricChip: View {
    @Environment(\.pizzTheme) private var theme
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(theme.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(theme.text)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(theme.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 8
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        ZStack {
            Circle()
                .stroke(theme.cardStroke, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(theme.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((min(max(progress, 0), 1) * 100).rounded()))%")
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(theme.text)
        }
    }
}

struct EmptyKitchen: View {
    @Environment(\.pizzTheme) private var theme
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "circle.dashed")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(theme.accent)
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.text)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(theme.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}

struct TimelineRow: View {
    @Environment(\.pizzTheme) private var theme
    let step: GuideStep
    let isCurrent: Bool
    var now: Date = Date()

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Circle()
                    .fill(step.isComplete ? theme.olive : (isCurrent ? theme.accent : theme.cardStroke))
                    .frame(width: 14, height: 14)
                Rectangle()
                    .fill(theme.cardStroke)
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
            .frame(width: 14)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    FermentoIcon(kind: step.kind.pizzIcon, size: 20, tint: isCurrent ? theme.accent : theme.secondary)
                    Text(TimeFormat.dayClock.string(from: step.scheduledAt))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(isCurrent ? theme.accent : theme.text)
                    Spacer()
                    if step.isComplete {
                        Text("zrobione")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.olive)
                    } else if isCurrent {
                        Text(TimeFormat.countdown(to: step.scheduledAt, now: now))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(theme.accent)
                    }
                }
                Text(step.title)
                    .font(.headline)
                    .foregroundStyle(theme.text)
                Text(step.instruction)
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, 18)
        }
    }
}

struct AppearMotion: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 18)
            .onAppear { withAnimation(.spring(duration: 0.45, bounce: 0.2)) { shown = true } }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.4), value: configuration.isPressed)
    }
}
