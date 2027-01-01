import SwiftUI

struct CornicioneCrossSectionView: View {
    @Environment(\.pizzTheme) private var theme
    let preview: CrustPreview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                FermentoIcon(kind: .cornicione, size: 18, tint: theme.accent)
                SectionLabel(text: "Podgląd rantu i przekroju")
            }
            Canvas { context, size in
                drawCrossSection(context: context, size: size)
            }
            .frame(height: 168)
            .background(theme.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .accessibilityLabel("Przekrój pizzy. Wysokość rantu \(Int((preview.dome * 100).rounded())) procent, otwartość miękiszu \(Int((preview.crumbOpenness * 100).rounded())) procent.")
            HStack {
                metric("Rant", preview.dome)
                metric("Miękisz", preview.crumbOpenness)
                metric("Panterka", preview.leopard)
            }
            Text(preview.caption)
                .font(.caption)
                .foregroundStyle(theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metric(_ title: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(theme.secondary)
            Text("\(Int((value * 100).rounded()))%")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(theme.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func drawCrossSection(context: GraphicsContext, size: CGSize) {
        let inset: CGFloat = 10
        let baseY = size.height - 22
        let width = size.width - inset * 2
        let dome = CGFloat(preview.dome)
        let rimHeight = 28 + dome * 78
        let crumbHeight = 16 + CGFloat(preview.crumbOpenness) * 22

        var dough = Path()
        dough.move(to: CGPoint(x: inset, y: baseY))
        dough.addQuadCurve(
            to: CGPoint(x: inset + width * 0.18, y: baseY - rimHeight),
            control: CGPoint(x: inset + width * 0.04, y: baseY - rimHeight * 0.35)
        )
        dough.addQuadCurve(
            to: CGPoint(x: inset + width * 0.82, y: baseY - rimHeight),
            control: CGPoint(x: inset + width * 0.50, y: baseY - crumbHeight)
        )
        dough.addQuadCurve(
            to: CGPoint(x: inset + width, y: baseY),
            control: CGPoint(x: inset + width * 0.96, y: baseY - rimHeight * 0.35)
        )
        dough.closeSubpath()

        context.fill(dough, with: .color(Color(red: 0.86, green: 0.70, blue: 0.46)))
        context.stroke(dough, with: .color(Color(red: 0.62, green: 0.38, blue: 0.20)), lineWidth: 1.4)

        var crumb = Path()
        crumb.move(to: CGPoint(x: inset + 16, y: baseY - 4))
        crumb.addQuadCurve(
            to: CGPoint(x: inset + width - 16, y: baseY - 4),
            control: CGPoint(x: inset + width * 0.5, y: baseY - crumbHeight + 4)
        )
        crumb.addLine(to: CGPoint(x: inset + width - 16, y: baseY - 2))
        crumb.addLine(to: CGPoint(x: inset + 16, y: baseY - 2))
        crumb.closeSubpath()
        context.fill(crumb, with: .color(Color(red: 0.96, green: 0.90, blue: 0.78).opacity(0.92)))

        let pocketCount = 5 + Int((preview.alveoli * 9).rounded())
        for index in 0..<pocketCount {
            let t = CGFloat(index + 1) / CGFloat(pocketCount + 1)
            let x = inset + width * (0.16 + t * 0.68)
            let wobble = sin(Double(index) * 1.7) * 6
            let y = baseY - 10 - CGFloat(preview.alveoli) * 16 + CGFloat(wobble)
            let radius = 3.2 + CGFloat(preview.alveoli) * (index.isMultiple(of: 2) ? 5.4 : 3.6)
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 1.6)
            context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.98, green: 0.95, blue: 0.88).opacity(0.95)))
            context.stroke(Path(ellipseIn: rect), with: .color(Color(red: 0.72, green: 0.52, blue: 0.32).opacity(0.55)), lineWidth: 0.8)
        }

        let spots = Int((preview.leopard * 8).rounded())
        for index in 0..<spots {
            let x = inset + width * (0.12 + CGFloat(index) * 0.10)
            let y = baseY - rimHeight + 10 + CGFloat(index % 3) * 5
            let rect = CGRect(x: x, y: y, width: 7, height: 4.5)
            context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.28, green: 0.12, blue: 0.08).opacity(0.55 + preview.leopard * 0.3)))
        }

        var stone = Path()
        stone.addRoundedRect(
            in: CGRect(x: inset - 4, y: baseY + 4, width: width + 8, height: 10),
            cornerSize: CGSize(width: 4, height: 4)
        )
        let stoneHeat = 0.25 + preview.bottomBake * 0.7
        context.fill(stone, with: .color(Color(red: 0.55 + stoneHeat * 0.3, green: 0.22, blue: 0.12).opacity(0.9)))
    }
}

struct OvenHeatMapView: View {
    @Environment(\.pizzTheme) private var theme
    let topC: Double
    let bottomC: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: "Mapa ciepła pieca")
            Canvas { context, size in
                drawOven(context: context, size: size)
            }
            .frame(height: 132)
            .accessibilityLabel("Mapa ciepła pieca. Góra \(Int(topC.rounded())) stopni, dół \(Int(bottomC.rounded())) stopni.")
            HStack {
                Text("Radiacja góry \(Int(topC.rounded()))°C")
                    .foregroundStyle(theme.ember)
                Spacer()
                Text("Kamień \(Int(bottomC.rounded()))°C")
                    .foregroundStyle(theme.accent)
            }
            .font(.caption.weight(.semibold).monospacedDigit())
            Text(balanceCopy)
                .font(.caption)
                .foregroundStyle(theme.secondary)
        }
    }

    private var balanceCopy: String {
        let delta = topC - bottomC
        if topC >= 420 && delta >= 60 {
            return "Mocna radiacja z góry i chłodniejszy kamień: rant urośnie, spód nie spali się od razu."
        }
        if abs(delta) < 25 {
            return "Góra i dół są blisko siebie. Pilnuj czasu, bo pizza rumieni się równo z obu stron."
        }
        if delta < 0 {
            return "Dół jest gorętszy od góry. Spód zejdzie szybciej niż rant."
        }
        return "Góra prowadzi kolor, dół trzyma spód. Różnica \(Int(delta.rounded()))°C jest czytelna na mapie."
    }

    private func drawOven(context: GraphicsContext, size: CGSize) {
        let cavity = CGRect(x: 18, y: 16, width: size.width - 36, height: size.height - 28)
        context.fill(
            Path(roundedRect: cavity, cornerRadius: 18),
            with: .color(Color(red: 0.08, green: 0.07, blue: 0.06))
        )
        context.stroke(
            Path(roundedRect: cavity, cornerRadius: 18),
            with: .color(Color(red: 0.85, green: 0.72, blue: 0.55).opacity(0.22)),
            lineWidth: 1
        )

        let topGlow = min(max((topC - 180) / 320, 0.12), 1)
        let topRect = CGRect(x: cavity.minX + 16, y: cavity.minY + 12, width: cavity.width - 32, height: 10)
        context.fill(
            Path(roundedRect: topRect, cornerRadius: 5),
            with: .color(Color(red: 0.95, green: 0.45 + topGlow * 0.3, blue: 0.12).opacity(0.35 + topGlow * 0.6))
        )
        context.fill(
            Path(ellipseIn: CGRect(x: cavity.midX - 70, y: cavity.minY + 8, width: 140, height: 46)),
            with: .color(Color(red: 0.95, green: 0.55, blue: 0.18).opacity(0.08 + topGlow * 0.22))
        )

        let stoneGlow = min(max((bottomC - 160) / 340, 0.12), 1)
        let stone = CGRect(x: cavity.minX + 14, y: cavity.maxY - 28, width: cavity.width - 28, height: 16)
        context.fill(
            Path(roundedRect: stone, cornerRadius: 6),
            with: .color(Color(red: 0.42 + stoneGlow * 0.28, green: 0.24, blue: 0.16))
        )
        context.fill(
            Path(ellipseIn: CGRect(x: cavity.midX - 80, y: cavity.maxY - 52, width: 160, height: 36)),
            with: .color(Color(red: 0.85, green: 0.32, blue: 0.16).opacity(0.08 + stoneGlow * 0.2))
        )

        var pizza = Path()
        pizza.addEllipse(in: CGRect(x: cavity.midX - 46, y: cavity.midY - 8, width: 92, height: 22))
        context.fill(pizza, with: .color(Color(red: 0.90, green: 0.76, blue: 0.52)))
    }
}
