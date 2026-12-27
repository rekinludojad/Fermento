import WidgetKit
import SwiftUI
import ActivityKit

struct BatchLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BatchActivityAttributes.self) { context in
            lockScreen(context: context)
                .activityBackgroundTint(Color(red: 0.173, green: 0.129, blue: 0.094))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.batchName)
                            .font(.headline)
                            .lineLimit(1)
                        Text(context.state.phaseName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.nextActionDate, style: .timer)
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.state.nextAction)
                            .font(.subheadline.weight(.semibold))
                        ProgressView(value: min(max(context.state.progress, 0), 1))
                            .tint(Color(red: 0.886, green: 0.478, blue: 0.345))
                    }
                }
            } compactLeading: {
                Image(systemName: "circle.hexagongrid.fill")
                    .foregroundStyle(Color(red: 0.886, green: 0.478, blue: 0.345))
            } compactTrailing: {
                Text(context.state.nextActionDate, style: .timer)
                    .font(.caption.monospacedDigit())
                    .frame(minWidth: 40)
            } minimal: {
                Image(systemName: "circle.hexagongrid.fill")
                    .foregroundStyle(Color(red: 0.886, green: 0.478, blue: 0.345))
            }
        }
    }

    private func lockScreen(context: ActivityViewContext<BatchActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(context.state.batchName)
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text(context.state.phaseName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            Text(context.state.nextAction)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            HStack {
                Text(context.state.nextActionDate, style: .timer)
                    .font(.title.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int((min(max(context.state.progress, 0), 1) * 100).rounded()))%")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.9))
            }
            ProgressView(value: min(max(context.state.progress, 0), 1))
                .tint(Color(red: 0.886, green: 0.478, blue: 0.345))
        }
        .padding(16)
    }
}
