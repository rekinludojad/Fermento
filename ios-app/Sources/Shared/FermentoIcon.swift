import SwiftUI

enum FermentoIconKind: String, CaseIterable, Hashable {
    case doughBall
    case oven
    case cornicione
    case levainJar
    case flour
    case fermentation
    case peel
    case chatBubble
}

struct FermentoIcon: View {
    var kind: FermentoIconKind
    var size: CGFloat = 28
    var tint: Color = .primary

    var body: some View {
        Canvas { context, canvasSize in
            let rect = CGRect(origin: .zero, size: canvasSize).insetBy(dx: canvasSize.width * 0.06, dy: canvasSize.height * 0.06)
            let stroke = StrokeStyle(lineWidth: max(1.6, canvasSize.width * 0.085), lineCap: .round, lineJoin: .round)
            draw(kind, in: rect, context: &context, tint: tint, stroke: stroke)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private func draw(
    _ kind: FermentoIconKind,
    in rect: CGRect,
    context: inout GraphicsContext,
    tint: Color,
    stroke: StrokeStyle
) {
    switch kind {
    case .doughBall:
        drawDoughBall(in: rect, context: &context, tint: tint, stroke: stroke)
    case .oven:
        drawOven(in: rect, context: &context, tint: tint, stroke: stroke)
    case .cornicione:
        drawCornicione(in: rect, context: &context, tint: tint, stroke: stroke)
    case .levainJar:
        drawLevainJar(in: rect, context: &context, tint: tint, stroke: stroke)
    case .flour:
        drawFlour(in: rect, context: &context, tint: tint, stroke: stroke)
    case .fermentation:
        drawFermentation(in: rect, context: &context, tint: tint, stroke: stroke)
    case .peel:
        drawPeel(in: rect, context: &context, tint: tint, stroke: stroke)
    case .chatBubble:
        drawChatBubble(in: rect, context: &context, tint: tint, stroke: stroke)
    }
}

private func drawChatBubble(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    var bubble = Path()
    bubble.move(to: CGPoint(x: rect.minX + rect.width * 0.18, y: rect.minY + rect.height * 0.16))
    bubble.addQuadCurve(
        to: CGPoint(x: rect.maxX - rect.width * 0.14, y: rect.minY + rect.height * 0.20),
        control: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.06)
    )
    bubble.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.14, y: rect.maxY - rect.height * 0.28))
    bubble.addQuadCurve(
        to: CGPoint(x: rect.minX + rect.width * 0.34, y: rect.maxY - rect.height * 0.24),
        control: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.12)
    )
    bubble.addLine(to: CGPoint(x: rect.minX + rect.width * 0.18, y: rect.maxY - rect.height * 0.08))
    bubble.addLine(to: CGPoint(x: rect.minX + rect.width * 0.20, y: rect.maxY - rect.height * 0.34))
    bubble.closeSubpath()
    context.fill(bubble, with: .color(tint.opacity(0.12)))
    context.stroke(bubble, with: .color(tint), style: stroke)

    for index in 0..<3 {
        let dot = CGRect(
            x: rect.minX + rect.width * (0.32 + CGFloat(index) * 0.16),
            y: rect.minY + rect.height * 0.43,
            width: rect.width * 0.07,
            height: rect.height * 0.07
        )
        context.fill(Path(ellipseIn: dot), with: .color(tint))
    }
}

private func drawDoughBall(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    let ball = CGRect(
        x: rect.minX + rect.width * 0.16,
        y: rect.minY + rect.height * 0.18,
        width: rect.width * 0.68,
        height: rect.height * 0.66
    )
    context.fill(Path(ellipseIn: ball), with: .color(tint.opacity(0.16)))
    context.stroke(Path(ellipseIn: ball), with: .color(tint), style: stroke)

    var left = Path()
    left.move(to: CGPoint(x: ball.minX + ball.width * 0.16, y: ball.midY + ball.height * 0.18))
    left.addQuadCurve(
        to: CGPoint(x: ball.midX - ball.width * 0.02, y: ball.minY + ball.height * 0.22),
        control: CGPoint(x: ball.minX + ball.width * 0.10, y: ball.minY + ball.height * 0.28)
    )
    var right = Path()
    right.move(to: CGPoint(x: ball.maxX - ball.width * 0.16, y: ball.midY + ball.height * 0.18))
    right.addQuadCurve(
        to: CGPoint(x: ball.midX + ball.width * 0.02, y: ball.minY + ball.height * 0.22),
        control: CGPoint(x: ball.maxX - ball.width * 0.10, y: ball.minY + ball.height * 0.28)
    )
    context.stroke(left, with: .color(tint), style: stroke)
    context.stroke(right, with: .color(tint), style: stroke)

    var seam = Path()
    seam.move(to: CGPoint(x: ball.midX, y: ball.minY + ball.height * 0.18))
    seam.addQuadCurve(
        to: CGPoint(x: ball.midX, y: ball.maxY - ball.height * 0.16),
        control: CGPoint(x: ball.midX + ball.width * 0.10, y: ball.midY)
    )
    context.stroke(seam, with: .color(tint.opacity(0.72)), style: stroke)
}

private func drawOven(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    var body = Path()
    body.move(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.maxY - rect.height * 0.10))
    body.addLine(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.44))
    body.addQuadCurve(
        to: CGPoint(x: rect.maxX - rect.width * 0.12, y: rect.minY + rect.height * 0.44),
        control: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.02)
    )
    body.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.12, y: rect.maxY - rect.height * 0.10))
    body.closeSubpath()
    context.fill(body, with: .color(tint.opacity(0.10)))
    context.stroke(body, with: .color(tint), style: stroke)

    let mouth = CGRect(
        x: rect.minX + rect.width * 0.28,
        y: rect.minY + rect.height * 0.40,
        width: rect.width * 0.44,
        height: rect.height * 0.36
    )
    context.stroke(Path(roundedRect: mouth, cornerRadius: rect.width * 0.05), with: .color(tint), style: stroke)

    let barHeight = max(2.4, rect.height * 0.055)
    let top = CGRect(x: mouth.minX + 4, y: mouth.minY + mouth.height * 0.20, width: mouth.width - 8, height: barHeight)
    let bottom = CGRect(x: mouth.minX + 4, y: mouth.maxY - mouth.height * 0.26, width: mouth.width - 8, height: barHeight)
    context.fill(Path(roundedRect: top, cornerRadius: barHeight / 2), with: .color(tint))
    context.fill(Path(roundedRect: bottom, cornerRadius: barHeight / 2), with: .color(tint.opacity(0.72)))
}

private func drawCornicione(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    var crust = Path()
    crust.move(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.maxY - rect.height * 0.30))
    crust.addLine(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.minY + rect.height * 0.42))
    crust.addQuadCurve(
        to: CGPoint(x: rect.minX + rect.width * 0.46, y: rect.minY + rect.height * 0.16),
        control: CGPoint(x: rect.minX + rect.width * 0.10, y: rect.minY + rect.height * 0.10)
    )
    crust.addQuadCurve(
        to: CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.minY + rect.height * 0.50),
        control: CGPoint(x: rect.minX + rect.width * 0.70, y: rect.minY + rect.height * 0.28)
    )
    crust.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.maxY - rect.height * 0.30))
    crust.closeSubpath()
    context.fill(crust, with: .color(tint.opacity(0.14)))
    context.stroke(crust, with: .color(tint), style: stroke)

    let holes = [
        CGRect(x: rect.minX + rect.width * 0.18, y: rect.minY + rect.height * 0.34, width: rect.width * 0.13, height: rect.height * 0.13),
        CGRect(x: rect.minX + rect.width * 0.30, y: rect.minY + rect.height * 0.50, width: rect.width * 0.10, height: rect.height * 0.10)
    ]
    for hole in holes {
        context.stroke(Path(ellipseIn: hole), with: .color(tint), style: stroke)
    }
}

private func drawLevainJar(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    let jar = CGRect(
        x: rect.minX + rect.width * 0.24,
        y: rect.minY + rect.height * 0.28,
        width: rect.width * 0.52,
        height: rect.height * 0.58
    )
    context.fill(Path(roundedRect: jar, cornerRadius: rect.width * 0.10), with: .color(tint.opacity(0.10)))
    context.stroke(Path(roundedRect: jar, cornerRadius: rect.width * 0.10), with: .color(tint), style: stroke)

    var lid = Path()
    lid.move(to: CGPoint(x: jar.minX - rect.width * 0.06, y: jar.minY))
    lid.addLine(to: CGPoint(x: jar.maxX + rect.width * 0.06, y: jar.minY))
    context.stroke(lid, with: .color(tint), style: stroke)

    var starter = Path()
    starter.move(to: CGPoint(x: jar.minX + 3, y: jar.midY + jar.height * 0.12))
    starter.addQuadCurve(
        to: CGPoint(x: jar.maxX - 3, y: jar.midY + jar.height * 0.08),
        control: CGPoint(x: jar.midX, y: jar.midY - jar.height * 0.18)
    )
    starter.addLine(to: CGPoint(x: jar.maxX - 3, y: jar.maxY - 3))
    starter.addLine(to: CGPoint(x: jar.minX + 3, y: jar.maxY - 3))
    starter.closeSubpath()
    context.fill(starter, with: .color(tint.opacity(0.16)))
    context.stroke(starter, with: .color(tint), style: stroke)

    let bubbles = [
        CGRect(x: jar.midX - rect.width * 0.10, y: jar.minY + jar.height * 0.14, width: rect.width * 0.09, height: rect.width * 0.09),
        CGRect(x: jar.midX + rect.width * 0.04, y: jar.minY + jar.height * 0.22, width: rect.width * 0.07, height: rect.width * 0.07)
    ]
    for bubble in bubbles {
        context.stroke(Path(ellipseIn: bubble), with: .color(tint), style: stroke)
    }
}

private func drawFlour(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    var sack = Path()
    sack.move(to: CGPoint(x: rect.minX + rect.width * 0.28, y: rect.minY + rect.height * 0.34))
    sack.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.28, y: rect.minY + rect.height * 0.34))
    sack.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.14, y: rect.maxY - rect.height * 0.10))
    sack.addLine(to: CGPoint(x: rect.minX + rect.width * 0.14, y: rect.maxY - rect.height * 0.10))
    sack.closeSubpath()
    context.fill(sack, with: .color(tint.opacity(0.12)))
    context.stroke(sack, with: .color(tint), style: stroke)

    var tie = Path()
    tie.move(to: CGPoint(x: rect.midX - rect.width * 0.12, y: rect.minY + rect.height * 0.34))
    tie.addQuadCurve(
        to: CGPoint(x: rect.midX + rect.width * 0.12, y: rect.minY + rect.height * 0.34),
        control: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.10)
    )
    context.stroke(tie, with: .color(tint), style: stroke)

    var grain = Path()
    grain.move(to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.46))
    grain.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.24))
    let kernels: [(CGFloat, CGFloat)] = [(0.56, -0.11), (0.56, 0.11), (0.68, -0.11), (0.68, 0.11)]
    for (y, dx) in kernels {
        grain.move(to: CGPoint(x: rect.midX, y: rect.minY + rect.height * y))
        grain.addLine(to: CGPoint(x: rect.midX + rect.width * dx, y: rect.minY + rect.height * (y - 0.08)))
    }
    context.stroke(grain, with: .color(tint), style: stroke)
}

private func drawFermentation(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    var curve = Path()
    curve.move(to: CGPoint(x: rect.minX + rect.width * 0.10, y: rect.maxY - rect.height * 0.22))
    curve.addQuadCurve(
        to: CGPoint(x: rect.maxX - rect.width * 0.10, y: rect.minY + rect.height * 0.28),
        control: CGPoint(x: rect.midX - rect.width * 0.08, y: rect.minY + rect.height * 0.18)
    )
    context.stroke(curve, with: .color(tint.opacity(0.78)), style: stroke)

    let bubbles = [
        CGRect(x: rect.minX + rect.width * 0.16, y: rect.minY + rect.height * 0.58, width: rect.width * 0.16, height: rect.width * 0.16),
        CGRect(x: rect.minX + rect.width * 0.40, y: rect.minY + rect.height * 0.36, width: rect.width * 0.22, height: rect.width * 0.22),
        CGRect(x: rect.minX + rect.width * 0.68, y: rect.minY + rect.height * 0.14, width: rect.width * 0.16, height: rect.width * 0.16)
    ]
    for bubble in bubbles {
        context.fill(Path(ellipseIn: bubble), with: .color(tint.opacity(0.12)))
        context.stroke(Path(ellipseIn: bubble), with: .color(tint), style: stroke)
    }
}

private func drawPeel(in rect: CGRect, context: inout GraphicsContext, tint: Color, stroke: StrokeStyle) {
    let blade = CGRect(
        x: rect.minX + rect.width * 0.06,
        y: rect.minY + rect.height * 0.22,
        width: rect.width * 0.50,
        height: rect.height * 0.50
    )
    context.fill(Path(roundedRect: blade, cornerRadius: rect.width * 0.12), with: .color(tint.opacity(0.12)))
    context.stroke(Path(roundedRect: blade, cornerRadius: rect.width * 0.12), with: .color(tint), style: stroke)

    let pizza = CGRect(
        x: blade.midX - blade.width * 0.22,
        y: blade.midY - blade.height * 0.22,
        width: blade.width * 0.44,
        height: blade.height * 0.44
    )
    context.fill(Path(ellipseIn: pizza), with: .color(tint.opacity(0.28)))
    context.stroke(Path(ellipseIn: pizza), with: .color(tint), style: stroke)

    let handle = CGRect(
        x: blade.maxX - 1,
        y: blade.midY - max(1.8, rect.height * 0.045),
        width: rect.maxX - blade.maxX - rect.width * 0.04,
        height: max(3.6, rect.height * 0.09)
    )
    context.fill(Path(roundedRect: handle, cornerRadius: handle.height / 2), with: .color(tint))
}

extension LivePhaseKind {
    var pizzIcon: FermentoIconKind {
        switch self {
        case .mixing: return .flour
        case .balling: return .doughBall
        case .cooling: return .fermentation
        case .tempering: return .peel
        }
    }
}
