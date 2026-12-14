import AidenCore
import Combine
import SwiftUI

@MainActor
private final class HoverTooltipState: ObservableObject {
    @Published var text: String?
}

/// Read-only hardware sensor bar: bare flat Fellow vector icons (visually distinct from clickable pills)
/// with an instant floating tooltip on hover + `.help(...)` for accessibility.
struct SensorIconRow: View {
    let basket: BasketKind
    let carafePresent: Bool
    let lidClosed: Bool
    let missingWater: Bool

    @StateObject private var hover = HoverTooltipState()

    var body: some View {
        HStack(spacing: 0) {
            sensorItem(
                accent: basketColor,
                isAlert: basketIsAlert,
                tooltip: basketTooltip
            ) {
                BasketVectorIcon(kind: basket, carafePresent: carafePresent, color: basketColor)
            }

            divider

            sensorItem(
                accent: lidClosed ? FellowTheme.basketGreen : FellowTheme.heaterCoral,
                isAlert: !lidClosed,
                tooltip: lidClosed ? "Couvercle fermé" : "Couvercle ouvert"
            ) {
                LidVectorIcon(isClosed: lidClosed, color: lidClosed ? FellowTheme.basketGreen : FellowTheme.heaterCoral)
            }

            divider

            sensorItem(
                accent: missingWater ? FellowTheme.heaterCoral : FellowTheme.pumpCyan,
                isAlert: missingWater,
                tooltip: missingWater ? "Réservoir d'eau vide" : "Eau OK"
            ) {
                WaterVectorIcon(isMissing: missingWater, color: missingWater ? FellowTheme.heaterCoral : FellowTheme.pumpCyan)
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 6)
        .overlay(alignment: .top) {
            if let tip = hover.text {
                Text(tip)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(FellowTheme.obsidian.opacity(0.92), in: Capsule(style: .continuous))
                    .shadow(color: Color.black.opacity(0.18), radius: 6, y: 2)
                    .offset(y: -26)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .zIndex(20)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.black.opacity(0.08))
            .frame(width: 1, height: 14)
    }

    private var basketIsAlert: Bool {
        basket == .none || (basket == .batch && !carafePresent)
    }

    private var basketColor: Color {
        switch basket {
        case .singleServe: return FellowTheme.basketGreen
        case .batch: return carafePresent ? FellowTheme.basketBlue : FellowTheme.bloomAmber
        case .none: return FellowTheme.heaterCoral
        }
    }

    private var basketTooltip: String {
        switch basket {
        case .singleServe: return "Panier Single Serve (vert)"
        case .batch: return carafePresent ? "Panier Batch (bleu) · carafe en place" : "Panier Batch (bleu) · carafe absente"
        case .none: return "Aucun panier inséré"
        }
    }

    private func sensorItem<Icon: View>(
        accent: Color,
        isAlert: Bool,
        tooltip: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        ZStack {
            if isAlert {
                Circle()
                    .fill(accent.opacity(0.14))
                    .frame(width: 28, height: 28)
            }
            icon()
                .frame(width: 21, height: 21)
                .shadow(color: accent.opacity(isAlert ? 0.45 : 0.22), radius: isAlert ? 4 : 2)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 28)
        .contentShape(Rectangle())
        .onHover { inside in
            if inside {
                hover.text = tooltip
            } else if hover.text == tooltip {
                hover.text = nil
            }
        }
        .help(tooltip)
    }
}

/// Fellow Aiden cone (green, single stream) vs flat-bottom batch (blue, 3-stream) basket icon.
struct BasketVectorIcon: View {
    let kind: BasketKind
    let carafePresent: Bool
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let strokeStyle = StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)

            switch kind {
            case .singleServe:
                var stream = Path()
                stream.move(to: CGPoint(x: w * 0.50, y: h * 0.12))
                stream.addLine(to: CGPoint(x: w * 0.50, y: h * 0.28))
                ctx.stroke(stream, with: .color(color), style: strokeStyle)

                var cone = Path()
                cone.move(to: CGPoint(x: w * 0.16, y: h * 0.34))
                cone.addLine(to: CGPoint(x: w * 0.84, y: h * 0.34))
                cone.addLine(to: CGPoint(x: w * 0.58, y: h * 0.86))
                cone.addLine(to: CGPoint(x: w * 0.42, y: h * 0.86))
                cone.closeSubpath()
                ctx.fill(cone, with: .color(color.opacity(0.16)))
                ctx.stroke(cone, with: .color(color), style: strokeStyle)

            case .batch:
                for xFrac in [0.33, 0.50, 0.67] {
                    var stream = Path()
                    stream.move(to: CGPoint(x: w * xFrac, y: h * 0.12))
                    stream.addLine(to: CGPoint(x: w * xFrac, y: h * 0.26))
                    ctx.stroke(stream, with: .color(color), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                }

                var flat = Path()
                flat.move(to: CGPoint(x: w * 0.15, y: h * 0.34))
                flat.addLine(to: CGPoint(x: w * 0.85, y: h * 0.34))
                flat.addLine(to: CGPoint(x: w * 0.75, y: h * 0.84))
                flat.addLine(to: CGPoint(x: w * 0.25, y: h * 0.84))
                flat.closeSubpath()
                ctx.fill(flat, with: .color(color.opacity(0.16)))
                ctx.stroke(flat, with: .color(color), style: strokeStyle)

                if !carafePresent {
                    let dot = CGRect(x: w * 0.76, y: h * 0.10, width: 4.5, height: 4.5)
                    ctx.fill(Path(ellipseIn: dot), with: .color(FellowTheme.heaterCoral))
                }

            case .none:
                var cone = Path()
                cone.move(to: CGPoint(x: w * 0.18, y: h * 0.30))
                cone.addLine(to: CGPoint(x: w * 0.82, y: h * 0.30))
                cone.addLine(to: CGPoint(x: w * 0.58, y: h * 0.82))
                cone.addLine(to: CGPoint(x: w * 0.42, y: h * 0.82))
                cone.closeSubpath()
                ctx.stroke(cone, with: .color(color.opacity(0.75)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round, dash: [2.5, 2.5]))

                var slash = Path()
                slash.move(to: CGPoint(x: w * 0.20, y: h * 0.82))
                slash.addLine(to: CGPoint(x: w * 0.80, y: h * 0.20))
                ctx.stroke(slash, with: .color(color), style: strokeStyle)
            }
        }
    }
}

/// Brewer lid closed (flat sealed) vs open (hinged lid lifted).
struct LidVectorIcon: View {
    let isClosed: Bool
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let stroke = StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)

            let bodyRect = CGRect(x: w * 0.18, y: h * 0.46, width: w * 0.64, height: h * 0.38)
            let bodyPath = Path(roundedRect: bodyRect, cornerRadius: 3)
            ctx.fill(bodyPath, with: .color(color.opacity(0.14)))
            ctx.stroke(bodyPath, with: .color(color), style: stroke)

            if isClosed {
                var lid = Path()
                lid.move(to: CGPoint(x: w * 0.14, y: h * 0.38))
                lid.addLine(to: CGPoint(x: w * 0.86, y: h * 0.38))
                ctx.stroke(lid, with: .color(color), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))

                var knob = Path()
                knob.move(to: CGPoint(x: w * 0.40, y: h * 0.27))
                knob.addLine(to: CGPoint(x: w * 0.60, y: h * 0.27))
                ctx.stroke(knob, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            } else {
                var lid = Path()
                lid.move(to: CGPoint(x: w * 0.18, y: h * 0.38))
                lid.addLine(to: CGPoint(x: w * 0.78, y: h * 0.14))
                ctx.stroke(lid, with: .color(color), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
            }
        }
    }
}

/// Clean water droplet icon (filled luminous cyan when OK, outlined + slash when empty).
struct WaterVectorIcon: View {
    let isMissing: Bool
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let stroke = StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)

            var drop = Path()
            drop.move(to: CGPoint(x: w * 0.50, y: h * 0.14))
            drop.addCurve(
                to: CGPoint(x: w * 0.22, y: h * 0.60),
                control1: CGPoint(x: w * 0.36, y: h * 0.34),
                control2: CGPoint(x: w * 0.22, y: h * 0.46)
            )
            drop.addArc(
                center: CGPoint(x: w * 0.50, y: h * 0.60),
                radius: w * 0.28,
                startAngle: .degrees(180),
                endAngle: .degrees(0),
                clockwise: true
            )
            drop.addCurve(
                to: CGPoint(x: w * 0.50, y: h * 0.14),
                control1: CGPoint(x: w * 0.78, y: h * 0.46),
                control2: CGPoint(x: w * 0.64, y: h * 0.34)
            )
            drop.closeSubpath()

            if isMissing {
                ctx.fill(drop, with: .color(color.opacity(0.10)))
                ctx.stroke(drop, with: .color(color), style: stroke)
                var slash = Path()
                slash.move(to: CGPoint(x: w * 0.20, y: h * 0.84))
                slash.addLine(to: CGPoint(x: w * 0.80, y: h * 0.18))
                ctx.stroke(slash, with: .color(color), style: stroke)
            } else {
                ctx.fill(drop, with: .color(color.opacity(0.22)))
                ctx.stroke(drop, with: .color(color), style: stroke)
                var shine = Path()
                shine.move(to: CGPoint(x: w * 0.34, y: h * 0.62))
                shine.addQuadCurve(
                    to: CGPoint(x: w * 0.43, y: h * 0.74),
                    control: CGPoint(x: w * 0.35, y: h * 0.72)
                )
                ctx.stroke(shine, with: .color(color), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
        }
    }
}
