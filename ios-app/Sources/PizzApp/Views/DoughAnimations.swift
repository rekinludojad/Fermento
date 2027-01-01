import SwiftUI

struct ElectricOvenAnimation: View {
    var topC: Double
    var bottomC: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animationStart = Date()

    var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: 0.45, paused: reduceMotion)) { timeline in
                let elapsed = max(0, timeline.date.timeIntervalSince(animationStart))
                let frame = reduceMotion ? 0 : min(3, Int(elapsed / 1.1) % 4)
                ZStack(alignment: .topLeading) {
                    Image("ElectricOvenSprite")
                        .resizable()
                        .frame(width: proxy.size.width * 2, height: proxy.size.height * 2)
                        .offset(x: -CGFloat(frame % 2) * proxy.size.width, y: -CGFloat(frame / 2) * proxy.size.height)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .clipped()
            }
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .bottomLeading) {
            HStack(spacing: 6) {
                Circle().fill(Color(red: 1, green: 0.43, blue: 0.12)).frame(width: 6, height: 6)
                Text("WIZUALIZACJA WYPIEKU · GÓRA \(Int(topC.rounded()))° / DÓŁ \(Int(bottomC.rounded()))°")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(0.35)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.black.opacity(0.68), in: Capsule())
            .padding(9)
        }
        .accessibilityLabel("Animacja elektrycznego pieca. Grzałki góra \(Int(topC.rounded())) stopni, dół \(Int(bottomC.rounded())) stopni.")
    }
}

struct DoughRiseView: View {
    var progress: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tick = false

    var body: some View {
        let maturity = min(max(progress, 0), 1.25)
        TimelineView(.animation(minimumInterval: reduceMotion ? 10 : 1 / 20, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                let rise = 0.42 + min(maturity, 1) * 0.38
                let dome = CGRect(
                    x: size.width * 0.18,
                    y: size.height * (0.78 - rise),
                    width: size.width * 0.64,
                    height: size.height * rise
                )
                let color = doughColor(maturity)
                context.fill(Path(ellipseIn: dome), with: .color(color))
                context.fill(
                    Path(ellipseIn: CGRect(x: dome.minX + 10, y: dome.minY + 8, width: dome.width * 0.35, height: dome.height * 0.22)),
                    with: .color(.white.opacity(0.18))
                )
                if !reduceMotion {
                    for i in 0..<7 {
                        let phase = t * (0.4 + Double(i) * 0.07) + Double(i)
                        let x = dome.minX + dome.width * (0.2 + 0.1 * Double(i % 5))
                        let y = dome.maxY - 8 - CGFloat((sin(phase) + 1) * 10) - CGFloat(maturity * 18)
                        let r = 2.2 + CGFloat(i % 3)
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(0.28)))
                    }
                }
            }
        }
        .frame(width: 62, height: 62)
        .accessibilityLabel("Dojrzałość ciasta \(Int((min(progress, 1) * 100).rounded())) procent")
    }

    private func doughColor(_ maturity: Double) -> Color {
        if maturity < 0.7 {
            return Color(red: 0.90, green: 0.84, blue: 0.72)
        }
        if maturity < 1.05 {
            return Color(red: 0.93, green: 0.78, blue: 0.48)
        }
        return Color(red: 0.85, green: 0.42, blue: 0.28)
    }
}

enum MixerPhase {
    case combining
    case water
    case gluten

    var polishName: String {
        switch self {
        case .combining: return "Wstępne łączenie"
        case .water: return "Dolewanie wody"
        case .gluten: return "Domykanie glutenu"
        }
    }

    var speed: Double {
        switch self {
        case .combining: return 0.6
        case .water: return 1.0
        case .gluten: return 1.5
        }
    }

    static func from(step: GuideStep?) -> MixerPhase {
        switch step?.kind {
        case .autolyse, .mixPreferment: return .combining
        case .addLeaven, .addSalt, .addOil: return .water
        default: return .gluten
        }
    }
}

struct MixerBowlView: View {
    var phase: MixerPhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 10 : 1 / 30, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate * phase.speed
                let bowl = CGRect(x: size.width * 0.12, y: size.height * 0.28, width: size.width * 0.76, height: size.height * 0.58)
                context.stroke(Path(ellipseIn: bowl), with: .color(Palette.stoneText), lineWidth: 3)
                context.fill(Path(ellipseIn: bowl.insetBy(dx: 8, dy: 10)), with: .color(Palette.charcoal))

                for index in 0..<4 {
                    let angle = t * 0.75 + Double(index) * (.pi / 2)
                    let x = size.width * 0.5 + CGFloat(cos(angle)) * size.width * 0.34
                    let y = size.height * 0.57 + CGFloat(sin(angle)) * size.height * 0.20
                    context.fill(
                        Path(ellipseIn: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)),
                        with: .color(Palette.ember.opacity(0.9))
                    )
                }

                var dough = Path()
                let cx = size.width * 0.5
                let cy = size.height * 0.58
                dough.addEllipse(in: CGRect(x: cx - 34, y: cy - 18, width: 68, height: 36))
                context.fill(dough, with: .color(Color(red: 0.90, green: 0.82, blue: 0.68)))

                if !reduceMotion {
                    for index in 0..<3 {
                        let angle = t * 1.6 + Double(index) * (.pi * 2 / 3)
                        let x = cx + CGFloat(cos(angle)) * 20
                        let y = cy + CGFloat(sin(angle)) * 8
                        context.fill(
                            Path(ellipseIn: CGRect(x: x - 3, y: y - 2, width: 6, height: 4)),
                            with: .color(Color(red: 0.68, green: 0.48, blue: 0.30).opacity(0.75))
                        )
                    }
                }

                let hookAngle = t * 2.2
                var hook = Path()
                hook.move(to: CGPoint(x: cx, y: size.height * 0.12))
                hook.addLine(to: CGPoint(x: cx + CGFloat(cos(hookAngle)) * 16, y: cy))
                hook.addQuadCurve(
                    to: CGPoint(x: cx + CGFloat(cos(hookAngle + 1.2)) * 22, y: cy + 10),
                    control: CGPoint(x: cx + 8, y: cy - 8)
                )
                context.stroke(hook, with: .color(Palette.ember), lineWidth: 3)
            }
        }
        .frame(height: 120)
        .overlay(alignment: .topLeading) {
            Text("MAXIMA MSM 50 · MIESIARKA SPIRALNA")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.45)
                .foregroundStyle(Palette.stoneText)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(Palette.charcoal.opacity(0.85), in: Capsule())
                .padding(.top, 5)
        }
        .overlay(alignment: .bottom) {
            Text(phase.polishName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.stoneText)
                .padding(.bottom, 4)
        }
    }
}
