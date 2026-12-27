import SwiftUI

struct OnboardingView: View {
    @Environment(\.pizzTheme) private var theme
    let onFinish: () -> Void
    @State private var page = 0

    private let pages: [(title: String, body: String, icon: PizzAppIconKind)] = [
        (
            "Kreator pod Twój piec i mąki",
            "Ustawiasz rant, piec góra/dół i mieszankę. Caputo Saccorosso i Pizzeria są przypięte, a hydracja liczy się z W na żywo.",
            .oven
        ),
        (
            "Prowadzenie za rączkę",
            "Kuchnia pokazuje następny krok, animację dzieży i rozrostu oraz Live Activity na Dynamic Island.",
            .doughBall
        ),
        (
            "118 mąk i doradca offline",
            "Atlas mąk zostaje na iPhonie. Doradca AI działa lokalnie, a gdy model jest niedostępny, odpowiada regułowy fallback.",
            .flour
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
                            PizzAppIcon(kind: pages[index].icon, size: 72, tint: theme.accent)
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
                        page += 1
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
