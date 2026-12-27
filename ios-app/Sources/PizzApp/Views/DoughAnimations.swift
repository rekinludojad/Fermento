import SwiftUI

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

                var dough = Path()
                let cx = size.width * 0.5
                let cy = size.height * 0.58
                dough.addEllipse(in: CGRect(x: cx - 34, y: cy - 18, width: 68, height: 36))
                context.fill(dough, with: .color(Color(red: 0.90, green: 0.82, blue: 0.68)))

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
        .overlay(alignment: .bottom) {
            Text(phase.polishName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.stoneText)
                .padding(.bottom, 4)
        }
    }
}
