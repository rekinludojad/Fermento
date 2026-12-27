import WidgetKit
import SwiftUI
import ActivityKit

private enum LivePalette {
    static let oven = Color(red: 0.043, green: 0.039, blue: 0.035)
    static let stone = Color(red: 0.114, green: 0.102, blue: 0.090)
    static let cream = Color(red: 0.969, green: 0.953, blue: 0.925)
    static let mute = Color(red: 0.651, green: 0.616, blue: 0.576)
    static let ember = Color(red: 0.949, green: 0.624, blue: 0.220)
    static let terracotta = Color(red: 0.851, green: 0.365, blue: 0.224)
    static let olive = Color(red: 0.620, green: 0.690, blue: 0.510)
}

struct BatchLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BatchActivityAttributes.self) { context in
            lockScreen(context: context)
                .activityBackgroundTint(LivePalette.oven)
                .activitySystemActionForegroundColor(LivePalette.cream)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        PhaseGlyph(kind: context.state.phaseKind, progress: context.state.progress)
                            .frame(width: 28, height: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.state.batchName)
                                .font(.headline)
                                .foregroundStyle(LivePalette.cream)
                                .lineLimit(1)
                            Text(context.state.phaseKind.polishName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(LivePalette.ember)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    LiveCountdown(range: context.state.countdownRange, size: 22)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(context.state.nextAction)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LivePalette.cream)
                        phaseDetail(context.state)
                        ProgressView(timerInterval: context.state.countdownRange, countsDown: true)
                            .tint(LivePalette.ember)
                    }
                }
            } compactLeading: {
                PhaseGlyph(kind: context.state.phaseKind, progress: context.state.progress)
                    .frame(width: 18, height: 18)
            } compactTrailing: {
                LiveCountdown(range: context.state.countdownRange, size: 13)
                    .frame(minWidth: 44)
            } minimal: {
                PhaseGlyph(kind: context.state.phaseKind, progress: context.state.progress)
                    .frame(width: 16, height: 16)
            }
        }
    }

    private func lockScreen(context: ActivityViewContext<BatchActivityAttributes>) -> some View {
        HStack(alignment: .center, spacing: 14) {
            PhaseGlyph(kind: context.state.phaseKind, progress: context.state.progress)
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(context.state.batchName)
                        .font(.headline)
                        .foregroundStyle(LivePalette.cream)
                        .lineLimit(1)
                    Spacer()
                    Text(context.state.phaseKind.polishName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LivePalette.ember)
                }
                Text(context.state.nextAction)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(LivePalette.cream)
                    .lineLimit(1)
                HStack(alignment: .firstTextBaseline) {
                    LiveCountdown(range: context.state.countdownRange, size: 28)
                    Spacer()
                    Text("\(context.state.maturityPercent)%")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(LivePalette.cream)
                }
                phaseDetail(context.state)
                ProgressView(timerInterval: context.state.countdownRange, countsDown: true)
                    .tint(LivePalette.ember)
            }
        }
        .padding(16)
    }

    @ViewBuilder
    private func phaseDetail(_ state: BatchActivityAttributes.ContentState) -> some View {
        switch state.phaseKind {
        case .mixing:
            Text("Dzieża · postęp fazy")
                .font(.caption)
                .foregroundStyle(LivePalette.mute)
        case .balling:
            Text("\(state.ballCount) kulek do skulowania")
                .font(.caption.weight(.semibold))
                .foregroundStyle(LivePalette.ember)
        case .cooling:
            Text(tempLine(state) + " · dojrzałość \(state.maturityPercent)%")
                .font(.caption)
                .foregroundStyle(LivePalette.mute)
        case .tempering:
            Text("Cel \(Int(state.targetTempC))°C · " + tempLine(state))
                .font(.caption)
                .foregroundStyle(LivePalette.mute)
        }
    }

    private func tempLine(_ state: BatchActivityAttributes.ContentState) -> String {
        if let temp = state.doughTempC {
            return String(format: "ciasto %.0f°C", temp)
        }
        return "temp. w dzienniku"
    }
}

private struct LiveCountdown: View {
    let range: ClosedRange<Date>
    var size: CGFloat

    var body: some View {
        Text(timerInterval: range, countsDown: true)
            .font(.system(size: size, weight: .semibold, design: .rounded).monospacedDigit())
            .foregroundStyle(LivePalette.cream)
            .multilineTextAlignment(.trailing)
            .minimumScaleFactor(0.7)
    }
}

private struct PhaseGlyph: View {
    let kind: LivePhaseKind
    let progress: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(LivePalette.stone, lineWidth: 3)
            Circle()
                .trim(from: 0, to: min(max(progress, 0.04), 1))
                .stroke(accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            glyph
        }
    }

    private var accent: Color {
        switch kind {
        case .mixing: return LivePalette.ember
        case .balling: return LivePalette.terracotta
        case .cooling: return LivePalette.olive
        case .tempering: return LivePalette.ember
        }
    }

    @ViewBuilder
    private var glyph: some View {
        switch kind {
        case .mixing:
            MixerMark()
                .padding(6)
        case .balling:
            Circle()
                .fill(LivePalette.cream.opacity(0.92))
                .padding(8)
                .overlay(
                    Circle()
                        .stroke(LivePalette.terracotta.opacity(0.7), lineWidth: 1)
                        .padding(8)
                )
        case .cooling:
            DoughDomeMark(progress: progress)
                .padding(7)
        case .tempering:
            Image(systemName: "sun.max.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LivePalette.ember)
        }
    }
}

private struct MixerMark: View {
    var body: some View {
        Canvas { context, size in
            let bowl = CGRect(x: size.width * 0.08, y: size.height * 0.38, width: size.width * 0.84, height: size.height * 0.52)
            context.stroke(Path(ellipseIn: bowl), with: .color(LivePalette.ember), lineWidth: 1.4)
            var hook = Path()
            hook.move(to: CGPoint(x: size.width * 0.5, y: size.height * 0.08))
            hook.addLine(to: CGPoint(x: size.width * 0.5, y: size.height * 0.55))
            hook.addQuadCurve(
                to: CGPoint(x: size.width * 0.72, y: size.height * 0.62),
                control: CGPoint(x: size.width * 0.5, y: size.height * 0.78)
            )
            context.stroke(hook, with: .color(LivePalette.cream), lineWidth: 1.5)
        }
    }
}

private struct DoughDomeMark: View {
    let progress: Double

    var body: some View {
        Canvas { context, size in
            let rise = 0.38 + min(max(progress, 0), 1) * 0.34
            let dome = CGRect(
                x: size.width * 0.12,
                y: size.height * (0.82 - rise),
                width: size.width * 0.76,
                height: size.height * rise
            )
            context.fill(Path(ellipseIn: dome), with: .color(LivePalette.cream.opacity(0.92)))
        }
    }
}
