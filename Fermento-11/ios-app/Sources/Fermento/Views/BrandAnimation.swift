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

    private func layer<V: View>(_ shape: V, size: CGFloat, delay: Double) -> some View {
        shape.frame(width: size, height: size)
            .scaleEffect(revealed || reduceMotion ? 1 : 0.01)
            .animation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.4).delay(delay), value: revealed)
    }

    private func topping<V: View>(_ shape: V, size: CGFloat, n: Int, radius: Double, delay: Double) -> some View {
        let angle = Double(n) * .pi / 3
        let shown = revealed || reduceMotion
        return shape.frame(width: size, height: size * 0.8)
            .offset(x: cos(angle) * radius, y: sin(angle) * radius - (shown ? 0 : 60))
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.35).delay(delay + Double(n) * 0.05), value: revealed)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 30) {
                ZStack {
                    // obwódka ognia
                    Circle().trim(from: 0, to: revealed ? 1 : 0)
                        .stroke(AngularGradient(colors: [.orange, .yellow, theme.accent, .orange], center: .center),
                                style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 250, height: 250).rotationEffect(.degrees(revealed ? 270 : -90))
                        .animation(.easeInOut(duration: 1.3), value: revealed)
                    // ciasto, sos, ser, bazylia
                    layer(Circle().fill(Color(red: 0.93, green: 0.72, blue: 0.42).gradient), size: 210, delay: 0.05)
                    layer(Circle().fill(theme.accent.gradient), size: 176, delay: 0.25)
                    ForEach(0..<6, id: \.self) { n in
                        topping(Circle().fill(theme.text), size: n % 2 == 0 ? 40 : 30, n: n, radius: 55, delay: 0.45)
                    }
                    ForEach(0..<3, id: \.self) { n in
                        topping(Ellipse().fill(Color.green.gradient), size: 24, n: n * 2 + 1, radius: 32, delay: 0.75)
                    }
                }
                .accessibilityHidden(true)
                Text("Fermento").font(.system(size: 46, weight: .bold, design: .serif))
                    .foregroundStyle(theme.text)
                    .opacity(revealed ? 1 : 0).offset(y: revealed ? 0 : 20)
                    .animation(.spring.delay(0.8), value: revealed)
            }
        }
        .onAppear {
            revealed = true
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.38 : 2.0)) {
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
