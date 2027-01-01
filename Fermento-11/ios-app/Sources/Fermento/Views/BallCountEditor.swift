import SwiftUI

struct BallCountEditor: View {
    @Environment(\.pizzTheme) private var theme
    @Binding var count: Int
    var title: String = "Kule"
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                Spacer()
                HStack(spacing: 4) {
                    TextField("Liczba", text: $draft)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .focused($focused)
                        .font(.headline.weight(.bold).monospacedDigit())
                        .frame(minWidth: 36)
                    Image(systemName: "pencil")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(focused ? theme.accent : theme.secondary.opacity(0.7))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(minWidth: 76, maxWidth: 108)
                .background(theme.background, in: Capsule())
                .overlay(Capsule().stroke(focused ? Palette.terracottaHot : Palette.warmBorder, lineWidth: focused ? 1.5 : 1))
                .foregroundStyle(theme.text)
                    .accessibilityLabel("\(title), wpisz liczbę")
                    .onSubmit { commitDraft() }
                Stepper(title, value: clampedCount, in: BallCountMath.range)
                    .labelsHidden()
            }
            Slider(
                value: Binding(
                    get: { Double(BallCountMath.clamp(count)) },
                    set: { count = BallCountMath.clamp(Int($0.rounded())) }
                ),
                in: Double(BallCountMath.minimum)...Double(BallCountMath.maximum),
                step: 1
            )
            .tint(theme.accent)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(BallCountMath.presets, id: \.self) { preset in
                        Button("\(preset)") {
                            count = preset
                            draft = "\(preset)"
                            KeyboardDismiss.resign()
                            Haptics.tap()
                        }
                        .buttonStyle(.bordered)
                        .tint(count == preset ? theme.accent : theme.secondary)
                    }
                }
            }
            .dismissesKeyboardInteractively()
            Text("Od 1 do 500 kul. Wpisz liczbę z klawiatury albo wybierz preset pizzerii.")
                .font(.caption)
                .foregroundStyle(theme.secondary)
        }
        .onAppear { draft = "\(count)" }
        .onChange(of: count) { _, newValue in
            let clamped = BallCountMath.clamp(newValue)
            if clamped != newValue {
                count = clamped
            }
            if !focused {
                draft = "\(clamped)"
            }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused { commitDraft() }
        }
        .onChange(of: draft) { _, newValue in
            let digits = newValue.filter(\.isNumber)
            if digits != newValue {
                draft = digits
                return
            }
            if let value = Int(digits), !digits.isEmpty {
                count = BallCountMath.clamp(value)
            }
        }
    }

    private var clampedCount: Binding<Int> {
        Binding(
            get: { BallCountMath.clamp(count) },
            set: { count = BallCountMath.clamp($0) }
        )
    }

    private func commitDraft() {
        if let value = Int(draft.filter(\.isNumber)) {
            count = BallCountMath.clamp(value)
        } else {
            count = BallCountMath.clamp(count)
        }
        draft = "\(count)"
    }
}
