import SwiftUI

struct OnboardingView: View {
    @Environment(\.pizzTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onFinish: () -> Void
    @State private var page = 0

    private let pages: [(title: String, body: String)] = [
        (
            "Start to menu całej pizzerii",
            "Wybierz produkcję, fermentację, mikser, piec albo wiedzę. Narzędzia są pogrupowane według pracy, a wyszukiwarka prowadzi prosto do funkcji."
        ),
        (
            "Kreator prosty w obsłudze. Pełny PRO.",
            "Ustaw kulki, gramaturę i czas. Dostajesz kompletną recepturę etapami, a pełna kontrola nad mąką, DDT, zaczynem i piecem pozostaje pod ręką."
        ),
        (
            "Partie pod kontrolą. Doradca pod ręką.",
            "Kuchnia prowadzi po godzinach i krokach. Osobny czat uwzględnia wybraną partię. Apple Intelligence uruchamia się tylko przy obsługiwanym języku; w pozostałych sytuacjach działa lokalny doradca regułowy."
        )
    ]

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button("Pomiń") { onFinish() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.secondary)
                        .accessibilityLabel("Pomiń wprowadzenie")
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        VStack(spacing: 22) {
                            AnimatedPizzLogo(size: 96)
                            Text(pages[index].title)
                                .font(.largeTitle.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                                .multilineTextAlignment(.center)
                            Text(pages[index].body)
                                .font(.body)
                                .foregroundStyle(theme.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 12)
                        }
                        .padding(.horizontal, 28)
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button(page == pages.count - 1 ? "Zaczynam w kuchni" : "Dalej") {
                    if page == pages.count - 1 {
                        onFinish()
                    } else {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.88)) {
                            page += 1
                        }
                        Haptics.tap()
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(theme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .preferredColorScheme(.dark)
    }
}
