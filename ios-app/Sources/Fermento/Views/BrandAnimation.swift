import SwiftUI

struct AnimatedPizzLogo: View {
    @Environment(\.pizzTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var entered = false
    @State private var orbit = false
    @State private var glow = false

    var size: CGFloat = 76

    var body: some View {
        ZStack {
            Circle()
                .fill(theme.accent.opacity(glow ? 0.19 : 0.07))
                .frame(width: size * 0.9, height: size * 0.9)
                .blur(radius: size * 0.12)
                .scaleEffect(glow ? 1.16 : 0.86)
                .animation(reduceMotion ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: glow)

            Circle()
                .stroke(theme.ember.opacity(0.48), style: StrokeStyle(lineWidth: max(1, size * 0.018), lineCap: .round, dash: [2, size * 0.075]))
                .padding(size * 0.065)
                .rotationEffect(.degrees(orbit ? 360 : 0))
                .animation(reduceMotion ? nil : .linear(duration: 22).repeatForever(autoreverses: false), value: orbit)

            Circle()
                .stroke(theme.cardStroke.opacity(0.8), lineWidth: max(1, size * 0.012))
                .padding(size * 0.16)

            Image("FermentoBrand")
                .resizable()
                .scaledToFill()
                .frame(width: size * 0.68, height: size * 0.68)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.17, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.17, style: .continuous)
                        .stroke(.white.opacity(0.12), lineWidth: max(0.7, size * 0.012))
                }
                .shadow(color: theme.ember.opacity(0.36), radius: size * 0.12, y: size * 0.04)

            Circle()
                .fill(theme.ember)
                .frame(width: max(3, size * 0.055), height: max(3, size * 0.055))
                .offset(x: size * 0.39, y: -size * 0.13)
                .opacity(glow ? 1 : 0.5)
                .animation(reduceMotion ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: glow)
        }
        .frame(width: size, height: size)
        .scaleEffect(entered ? 1 : 0.72)
        .rotationEffect(.degrees(entered ? 0 : -12))
        .opacity(entered ? 1 : 0)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.58, dampingFraction: 0.68)) {
                entered = true
            }
            guard !reduceMotion else { return }
            orbit = true
            glow = true
        }
        .accessibilityLabel("Logo Fermento — pizza w piecu")
    }
}

struct LaunchBrandScreen: View {
    @Environment(\.pizzTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onFinish: () -> Void
    @State private var revealed = false

    var body: some View {
        ZStack {
            ScreenBackground()
            RadialGradient(
                colors: [theme.accent.opacity(0.18), .clear],
                center: .center,
                startRadius: 28,
                endRadius: 260
            )
            .ignoresSafeArea()

            VStack(spacing: 17) {
                AnimatedPizzLogo(size: 112)
                Text("FERMENTO")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .tracking(5.5)
                    .foregroundStyle(theme.text)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 9)
                Capsule()
                    .fill(LinearGradient(colors: [theme.ember.opacity(0), theme.ember, theme.accent.opacity(0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 92, height: 1.5)
                    .scaleEffect(x: revealed ? 1 : 0.2, y: 1)
                Text("PRACOWNIA FERMENTACJI")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(2.4)
                    .foregroundStyle(theme.secondary)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 5)
            }
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.52, dampingFraction: 0.84).delay(0.18), value: revealed)
        }
        .onAppear {
            revealed = true
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.38 : 1.65)) {
                onFinish()
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct TabPageMotion<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isActive: Bool
    let content: Content
    @State private var visible = false

    init(isActive: Bool, @ViewBuilder content: () -> Content) {
        self.isActive = isActive
        self.content = content()
    }

    var body: some View {
        content
            .opacity(visible ? 1 : 0)
            .scaleEffect(visible ? 1 : 0.985)
            .offset(y: visible ? 0 : 8)
            .onAppear {
                if isActive { animateEntry() }
            }
            .onChange(of: isActive) { _, active in
                if active { animateEntry() }
            }
    }

    private func animateEntry() {
        guard !reduceMotion else {
            visible = true
            return
        }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { visible = false }
        DispatchQueue.main.async {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                visible = true
            }
        }
    }
}
