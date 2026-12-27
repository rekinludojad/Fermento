import SwiftUI

struct EditableSliderRow: View {
    @Environment(\.pizzTheme) private var theme
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    var unit: String = ""
    var digits: Int = 1
    var onCommit: (() -> Void)? = nil

    @State private var draftText = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                if !title.isEmpty {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.text)
                }
                Spacer(minLength: 8)
                TextField(unit.isEmpty ? "Wartość" : unit, text: $draftText)
                    .keyboardType(digits == 0 ? .numberPad : .decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($focused)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(theme.text)
                    .frame(minWidth: 78)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(focused ? theme.accent : theme.cardStroke, lineWidth: focused ? 1.5 : 1)
                    )
                    .accessibilityLabel("\(title), wpisz dokładną wartość")
                    .onSubmit { commitDraft() }
            }
            slider
                .tint(theme.accent)
        }
        .onAppear { syncDraftFromValue() }
        .onChange(of: value) { _, _ in
            if !focused { syncDraftFromValue() }
        }
        .onChange(of: focused) { _, isFocused in
            if isFocused {
                draftText = PolishNumberParser.format(value, digits: digits, unit: "")
            } else {
                commitDraft()
            }
        }
    }

    @ViewBuilder
    private var slider: some View {
        if let step {
            Slider(value: clampedBinding, in: range, step: step)
        } else {
            Slider(value: clampedBinding, in: range)
        }
    }

    private var clampedBinding: Binding<Double> {
        Binding(
            get: { PolishNumberParser.clamp(value, to: range) },
            set: { newValue in
                value = snapped(newValue)
                if !focused { syncDraftFromValue() }
            }
        )
    }

    private func snapped(_ raw: Double) -> Double {
        let clamped = PolishNumberParser.clamp(raw, to: range)
        guard let step, step > 0 else { return clamped }
        let steps = ((clamped - range.lowerBound) / step).rounded()
        return PolishNumberParser.clamp(range.lowerBound + steps * step, to: range)
    }

    private func syncDraftFromValue() {
        draftText = PolishNumberParser.format(value, digits: digits, unit: unit)
    }

    private func commitDraft() {
        let numeric = draftText.replacingOccurrences(of: unit, with: "")
        if let parsed = PolishNumberParser.parse(numeric) {
            value = snapped(parsed)
        }
        syncDraftFromValue()
        onCommit?()
    }
}
