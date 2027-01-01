import SwiftUI

struct ScreenBackground: View {
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        theme.background.ignoresSafeArea()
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
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(theme.card.opacity(0.78))
                    }
            }
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.10), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 28)
                    .allowsHitTesting(false)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(theme.cardStroke, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: Color.black.opacity(0.35), radius: 18, y: 10)
    }
}

struct SectionLabel: View {
    @Environment(\.pizzTheme) private var theme
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(1.2)
            .foregroundStyle(theme.secondary)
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
            .background(theme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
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
