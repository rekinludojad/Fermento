import SwiftUI

struct CardHeader: View {
    @Environment(\.pizzTheme) private var theme
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var termID: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.accent)
                }
                SectionLabel(text: title)
                if let termID {
                    InfoHelpButton(termID: termID)
                }
            }
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct LabeledPickerRow<Selection: Hashable, Content: View>: View {
    @Environment(\.pizzTheme) private var theme
    let title: String
    var termID: String? = nil
    @Binding var selection: Selection
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.secondary)
            if let termID {
                InfoHelpButton(termID: termID)
            }
            Spacer(minLength: 8)
            Picker(title, selection: $selection, content: content)
                .pickerStyle(.menu)
                .tint(theme.accent)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(theme.background, in: Capsule())
                .overlay(Capsule().stroke(Palette.warmBorder, lineWidth: 1))
                .frame(maxWidth: 190, alignment: .trailing)
        }
    }
}

struct SegmentedChoice<Value: Hashable & Identifiable>: View where Value: CaseIterable, Value.AllCases: RandomAccessCollection {
    @Environment(\.pizzTheme) private var theme
    let title: String
    var termID: String? = nil
    @Binding var selection: Value
    let label: (Value) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.secondary)
                if let termID {
                    InfoHelpButton(termID: termID)
                }
            }
            HStack(spacing: 6) {
                ForEach(Array(Value.allCases)) { item in
                    Button {
                        selection = item
                        Haptics.tap()
                    } label: {
                        Text(label(item))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selection == item ? theme.accent : theme.background, in: Capsule())
                            .foregroundStyle(selection == item ? Color.white : theme.text)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(theme.background.opacity(0.7), in: Capsule())
            .overlay(Capsule().stroke(Palette.warmBorder, lineWidth: 1))
        }
    }
}

struct LiveRecipeStrip: View {
    @Environment(\.pizzTheme) private var theme
    let recipe: DoughRecipe
    let waterC: Double

    var body: some View {
        let scaled = DoughMath.scale(recipe)
        let starter = scaled.preferment?.totalGrams ?? scaled.yeastGrams
        VStack(alignment: .leading, spacing: 6) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                chip(scaled.preferment == nil ? "Mąka" : "Mąka do dzieży", TimeFormat.grams(scaled.flourToAddGrams))
                chip(scaled.preferment == nil ? "Woda" : "Woda do dzieży", TimeFormat.grams(scaled.waterToAddGrams))
                chip("Sól", BakerPrecision.grams(scaled.saltGrams, fine: true))
                chip("Zaczyn", TimeFormat.grams(starter))
                chip("Woda DDT", PolishFormat.celsius(waterC))
                chip("Razem", TimeFormat.grams(scaled.totalDoughGrams))
            }
            if let hint = DDTMath.waterHint(waterC) {
                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(theme.ember)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(theme.card.opacity(0.96))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Palette.warmBorder.opacity(0.7)).frame(height: 1)
        }
    }

    private func chip(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(theme.secondary)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(theme.text)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
