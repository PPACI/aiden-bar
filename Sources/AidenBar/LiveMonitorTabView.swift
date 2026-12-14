import AidenCore
import SwiftUI

/// Variation F Live 2-Second Grafana-Grade Luminous Monitor.
/// Polling runs ONLY while this view is visible; rolling in-memory buffer only (no disk history).
struct LiveMonitorTabView: View {
    @ObservedObject var app: AppState

    private var latest: TelemetrySample? {
        app.liveSamples.last
    }

    private var inspected: TelemetrySample? {
        if let idx = app.hoveredSampleIndex, idx >= 0, idx < app.liveSamples.count {
            return app.liveSamples[idx]
        }
        return latest
    }

    var body: some View {
        VStack(spacing: 10) {
            // Top rounded glass live bar
            HStack(spacing: 8) {
                Circle()
                    .fill(app.isLivePolling ? FellowTheme.basketGreen : FellowTheme.inkMuted)
                    .frame(width: 8, height: 8)
                    .shadow(color: FellowTheme.basketGreen.opacity(0.75), radius: 4)

                Text("LIVE 2s")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(FellowTheme.basketGreen)

                Text("· \(currentPhaseHeadline)")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(FellowTheme.ink)
                    .lineLimit(1)

                Spacer()

                // Mini circular Fellow rainbow status ring
                Circle()
                    .stroke(FellowTheme.rainbowAngular, lineWidth: 2.5)
                    .frame(width: 15, height: 15)

                Text(formatElapsed(app.liveElapsedSeconds))
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(FellowTheme.ink)

                Button {
                    app.clearLiveBuffer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(FellowTheme.inkMuted)
                }
                .buttonStyle(.plain)
                .help("Effacer le buffer mémoire")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .liquidGlassCard(cornerRadius: 16, tintWhite: 0.65)

            if let err = app.liveError {
                Text(err)
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(FellowTheme.heaterCoral)
                    .lineLimit(2)
            }

            // Chart 1: Thermal & Phase Ribbon (Grafana luminous gradient + interactive hover tooltip)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Thermal & Phase Ribbon")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                    Spacer()
                    Text("\(app.liveSamples.count) pts · mémoire vive")
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(FellowTheme.inkMuted)
                }

                // Rounded phase pill strip
                phasePillRibbon

                ZStack(alignment: .bottomTrailing) {
                    ThermalGlowChart(
                        samples: app.liveSamples,
                        hoveredIndex: $app.hoveredSampleIndex
                    )
                    .frame(height: 82)

                    if let pt = inspected {
                        Text(tooltipText(for: pt))
                            .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(FellowTheme.ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.8), lineWidth: 0.8))
                            .padding(4)
                    }
                }
            }
            .padding(11)
            .liquidGlassCard(cornerRadius: 18, tintWhite: 0.68)

            // Chart 2: Actuators — Luminous Grafana Step-Area (heaterOn + pumpOn)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Actuators · Chauffe & Pompe")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                    Spacer()
                    HStack(spacing: 8) {
                        legendDot(color: FellowTheme.heaterCoral, label: "heaterOn")
                        legendDot(color: FellowTheme.pumpCyan, label: "pumpOn")
                    }
                }

                ActuatorsGrafanaChart(
                    samples: app.liveSamples,
                    hoveredIndex: $app.hoveredSampleIndex
                )
                .frame(height: 76)
            }
            .padding(11)
            .liquidGlassCard(cornerRadius: 18, tintWhite: 0.68)

            // Chart 3: Shadow Sparkline + bottom rounded sensor pills
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("Shadow Sparkline")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                    Spacer()
                    Text(shadowRangeLabel)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(FellowTheme.shadowIndigo)
                }

                ShadowSparklineChart(
                    samples: app.liveSamples,
                    hoveredIndex: $app.hoveredSampleIndex
                )
                .frame(height: 44)

                HStack(spacing: 6) {
                    sensorPill(
                        label: "Couvercle",
                        value: (latest?.lidClosed ?? app.device?.authoritativeLidClosed ?? false) ? "Fermé" : "Ouvert",
                        ok: (latest?.lidClosed ?? app.device?.authoritativeLidClosed ?? false)
                    )
                    sensorPill(
                        label: "Panier",
                        value: basketWord(latest?.basket ?? app.device?.basketKind ?? .none),
                        ok: (latest?.basket ?? app.device?.basketKind ?? .none) != .none
                    )
                    sensorPill(
                        label: "Eau",
                        value: (latest?.missingWater ?? app.device?.authoritativeMissingWater ?? false) ? "Vide" : "OK",
                        ok: !(latest?.missingWater ?? app.device?.authoritativeMissingWater ?? false)
                    )
                }
            }
            .padding(11)
            .liquidGlassCard(cornerRadius: 18, tintWhite: 0.68)
        }
    }

    private var currentPhaseHeadline: String {
        let phase = latest?.phase ?? app.device?.brewPhase ?? .idle
        if let temp = latest?.targetTemperatureC {
            return "\(phase.displayName) · \(Int(temp.rounded()))°C"
        }
        return phase.displayName
    }

    private var phasePillRibbon: some View {
        let activePhase = inspected?.phase ?? .idle
        let stages: [(label: String, matches: (BrewPhase) -> Bool, color: Color)] = [
            ("Bloom", { $0 == .bloom }, FellowTheme.bloomAmber),
            ("Pulse 1", { $0 == .pulse1 }, Color(red: 0.14, green: 0.74, blue: 0.44)),
            ("Pulse 2", { $0 == .pulse2 }, Color(red: 0.08, green: 0.72, blue: 0.70)),
            ("Pulse 3", { $0 == .pulse3 || $0 == .pulse4 || $0 == .pulse5 }, FellowTheme.pumpCyan),
            ("Drip", { $0 == .dripFinish }, FellowTheme.dripViolet),
        ]
        return HStack(spacing: 4) {
            ForEach(stages, id: \.label) { stage in
                let isCurrent = stage.matches(activePhase)
                Text(stage.label)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 3.5)
                    .background(
                        stage.color.opacity(isCurrent ? 1.0 : 0.42),
                        in: Capsule()
                    )
                    .shadow(color: isCurrent ? stage.color.opacity(0.6) : .clear, radius: 4)
            }
        }
    }

    private var shadowRangeLabel: String {
        let versions = app.liveSamples.compactMap(\.shadowVersion)
        guard let first = versions.first, let last = versions.last else {
            if let v = app.device?.version { return "v\(v)" }
            return "—"
        }
        return first == last ? "v\(last)" : "v\(first) → v\(last)"
    }

    private func tooltipText(for sample: TelemetrySample) -> String {
        let dt = Int(sample.timestamp.timeIntervalSince(app.liveSamples.first?.timestamp ?? sample.timestamp))
        let temp = sample.targetTemperatureC.map { "\(Int($0.rounded()))°C" } ?? "—"
        let heat = sample.heaterOn ? "Chauffe ON" : "Chauffe off"
        return "t+\(dt)s · \(sample.phase.displayName) · \(temp) · \(heat)"
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundStyle(FellowTheme.inkSecondary)
        }
    }

    private func sensorPill(label: String, value: String, ok: Bool) -> some View {
        HStack(spacing: 3) {
            Text("\(label):")
                .font(.system(size: 9.5, weight: .medium, design: .rounded))
                .foregroundStyle(FellowTheme.inkMuted)
            Text(value)
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .foregroundStyle(ok ? FellowTheme.ink : FellowTheme.heaterCoral)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4.5)
        .frame(maxWidth: .infinity)
        .liquidGlassPill(selectedRainbow: false)
    }

    private func basketWord(_ kind: BasketKind) -> String {
        switch kind {
        case .singleServe: return "Vert"
        case .batch: return "Bleu"
        case .none: return "Aucun"
        }
    }

    private func formatElapsed(_ sec: Int) -> String {
        String(format: "%02d:%02d", sec / 60, sec % 60)
    }
}

// MARK: - Grafana-grade Luminous Canvases (synchronized hover crosshair)

private struct ThermalGlowChart: View {
    let samples: [TelemetrySample]
    @Binding var hoveredIndex: Int?

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                drawGrid(ctx: ctx, size: size, rows: 3, cols: 5)
                guard samples.count >= 2 else {
                    drawWaitingLabel(ctx: ctx, size: size)
                    return
                }

                // Plot target temperature (84..99 °C), falling back to a calm baseline at 85 °C when idle
                let minY: Double = 84.0
                let maxY: Double = 99.0
                let pts = samples.enumerated().map { idx, s -> CGPoint in
                    let x = size.width * CGFloat(idx) / CGFloat(samples.count - 1)
                    let val = s.targetTemperatureC ?? 85.0
                    let norm = max(0, min(1, (val - minY) / (maxY - minY)))
                    let y = size.height - 6 - (size.height - 14) * CGFloat(norm)
                    return CGPoint(x: x, y: y)
                }

                let path = smoothPath(pts)
                var area = path
                area.addLine(to: CGPoint(x: size.width, y: size.height))
                area.addLine(to: CGPoint(x: 0, y: size.height))
                area.closeSubpath()

                ctx.drawLayer { layer in
                    layer.clip(to: area)
                    layer.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .linearGradient(
                            Gradient(colors: FellowTheme.linearRainbowColors.map { $0.opacity(0.36) }),
                            startPoint: .zero,
                            endPoint: CGPoint(x: size.width, y: 0)
                        )
                    )
                    layer.blendMode = .destinationIn
                    layer.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .linearGradient(
                            Gradient(colors: [.white, .white.opacity(0.02)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 0, y: size.height)
                        )
                    )
                }

                let stroke = GraphicsContext.Shading.linearGradient(
                    Gradient(colors: FellowTheme.linearRainbowColors),
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: 0)
                )
                ctx.drawLayer { glow in
                    glow.addFilter(.blur(radius: 3.5))
                    glow.stroke(path, with: stroke, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                }
                ctx.stroke(path, with: stroke, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))

                drawCrosshair(ctx: ctx, size: size, count: samples.count, hoveredIndex: hoveredIndex, highlightPoint: hoveredIndex.flatMap { $0 < pts.count ? pts[$0] : nil })
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                updateHover(phase: phase, width: geo.size.width, count: samples.count, hoveredIndex: $hoveredIndex)
            }
        }
    }
}

private struct ActuatorsGrafanaChart: View {
    let samples: [TelemetrySample]
    @Binding var hoveredIndex: Int?

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                drawGrid(ctx: ctx, size: size, rows: 2, cols: 5)
                guard samples.count >= 2 else {
                    drawWaitingLabel(ctx: ctx, size: size)
                    return
                }

                let topH = size.height * 0.46
                let botTop = size.height * 0.54
                let botH = size.height * 0.42

                drawBinaryArea(
                    ctx: ctx,
                    values: samples.map(\.heaterOn),
                    yTop: 6,
                    yBot: topH,
                    width: size.width,
                    color: FellowTheme.heaterCoral
                )
                drawBinaryArea(
                    ctx: ctx,
                    values: samples.map(\.pumpOn),
                    yTop: botTop,
                    yBot: botTop + botH,
                    width: size.width,
                    color: FellowTheme.pumpCyan
                )

                drawCrosshair(ctx: ctx, size: size, count: samples.count, hoveredIndex: hoveredIndex, highlightPoint: nil)
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                updateHover(phase: phase, width: geo.size.width, count: samples.count, hoveredIndex: $hoveredIndex)
            }
        }
    }

    private func drawBinaryArea(
        ctx: GraphicsContext,
        values: [Bool],
        yTop: CGFloat,
        yBot: CGFloat,
        width: CGFloat,
        color: Color
    ) {
        var line = Path()
        var area = Path()
        for (i, on) in values.enumerated() {
            let x = width * CGFloat(i) / CGFloat(values.count - 1)
            let y = on ? yTop : yBot
            if i == 0 {
                line.move(to: CGPoint(x: x, y: y))
                area.move(to: CGPoint(x: x, y: yBot))
                area.addLine(to: CGPoint(x: x, y: y))
            } else {
                let prevY = values[i - 1] ? yTop : yBot
                line.addLine(to: CGPoint(x: x, y: prevY))
                line.addLine(to: CGPoint(x: x, y: y))
                area.addLine(to: CGPoint(x: x, y: prevY))
                area.addLine(to: CGPoint(x: x, y: y))
            }
        }
        area.addLine(to: CGPoint(x: width, y: yBot))
        area.closeSubpath()

        ctx.fill(
            area,
            with: .linearGradient(
                Gradient(colors: [color.opacity(0.36), color.opacity(0.03)]),
                startPoint: CGPoint(x: 0, y: yTop),
                endPoint: CGPoint(x: 0, y: yBot)
            )
        )
        ctx.drawLayer { glow in
            glow.addFilter(.blur(radius: 3))
            glow.stroke(line, with: .color(color.opacity(0.65)), lineWidth: 3.5)
        }
        ctx.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }
}

private struct ShadowSparklineChart: View {
    let samples: [TelemetrySample]
    @Binding var hoveredIndex: Int?

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                drawGrid(ctx: ctx, size: size, rows: 2, cols: 5)
                let versions = samples.compactMap(\.shadowVersion)
                guard samples.count >= 2, let minV = versions.min(), let maxV = versions.max() else {
                    return
                }
                let span = Double(max(2, maxV - minV))
                let pts = samples.enumerated().map { idx, s -> CGPoint in
                    let x = size.width * CGFloat(idx) / CGFloat(samples.count - 1)
                    let v = Double(s.shadowVersion ?? minV)
                    let norm = (v - Double(minV)) / span
                    let y = size.height - 5 - (size.height - 10) * CGFloat(norm)
                    return CGPoint(x: x, y: y)
                }

                var step = Path()
                var area = Path()
                for (i, pt) in pts.enumerated() {
                    if i == 0 {
                        step.move(to: pt)
                        area.move(to: CGPoint(x: pt.x, y: size.height))
                        area.addLine(to: pt)
                    } else {
                        let prev = pts[i - 1]
                        step.addLine(to: CGPoint(x: pt.x, y: prev.y))
                        step.addLine(to: pt)
                        area.addLine(to: CGPoint(x: pt.x, y: prev.y))
                        area.addLine(to: pt)
                    }
                }
                area.addLine(to: CGPoint(x: size.width, y: size.height))
                area.closeSubpath()

                ctx.fill(
                    area,
                    with: .linearGradient(
                        Gradient(colors: [FellowTheme.shadowIndigo.opacity(0.32), FellowTheme.shadowIndigo.opacity(0.02)]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: size.height)
                    )
                )
                ctx.drawLayer { glow in
                    glow.addFilter(.blur(radius: 2.5))
                    glow.stroke(step, with: .color(FellowTheme.shadowIndigo.opacity(0.55)), lineWidth: 3.2)
                }
                ctx.stroke(step, with: .color(FellowTheme.shadowIndigo), lineWidth: 1.9)

                drawCrosshair(ctx: ctx, size: size, count: samples.count, hoveredIndex: hoveredIndex, highlightPoint: hoveredIndex.flatMap { $0 < pts.count ? pts[$0] : nil })
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                updateHover(phase: phase, width: geo.size.width, count: samples.count, hoveredIndex: $hoveredIndex)
            }
        }
    }
}

// MARK: - Shared Canvas Helpers

private func drawGrid(ctx: GraphicsContext, size: CGSize, rows: Int, cols: Int) {
    let color = Color.black.opacity(0.055)
    for r in 0...rows {
        let y = size.height * CGFloat(r) / CGFloat(rows)
        var p = Path()
        p.move(to: CGPoint(x: 0, y: y))
        p.addLine(to: CGPoint(x: size.width, y: y))
        ctx.stroke(p, with: .color(color), lineWidth: 0.7)
    }
    for c in 1..<cols {
        let x = size.width * CGFloat(c) / CGFloat(cols)
        var p = Path()
        p.move(to: CGPoint(x: x, y: 0))
        p.addLine(to: CGPoint(x: x, y: size.height))
        ctx.stroke(p, with: .color(color), lineWidth: 0.7)
    }
}

private func drawWaitingLabel(ctx: GraphicsContext, size: CGSize) {
    ctx.draw(
        Text("Collecte en cours (2 s)...")
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(FellowTheme.inkMuted),
        at: CGPoint(x: size.width / 2, y: size.height / 2)
    )
}

private func smoothPath(_ pts: [CGPoint]) -> Path {
    var path = Path()
    guard let first = pts.first else { return path }
    path.move(to: first)
    for i in 1..<pts.count {
        let p0 = pts[i - 1]
        let p1 = pts[i]
        let midX = (p0.x + p1.x) / 2
        path.addCurve(
            to: p1,
            control1: CGPoint(x: midX, y: p0.y),
            control2: CGPoint(x: midX, y: p1.y)
        )
    }
    return path
}

private func drawCrosshair(
    ctx: GraphicsContext,
    size: CGSize,
    count: Int,
    hoveredIndex: Int?,
    highlightPoint: CGPoint?
) {
    guard let idx = hoveredIndex, count >= 2, idx >= 0, idx < count else { return }
    let x = size.width * CGFloat(idx) / CGFloat(count - 1)
    var line = Path()
    line.move(to: CGPoint(x: x, y: 0))
    line.addLine(to: CGPoint(x: x, y: size.height))
    ctx.stroke(line, with: .color(FellowTheme.ink.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
    if let pt = highlightPoint {
        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9, height: 9)), with: .color(.white))
        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 2.6, y: pt.y - 2.6, width: 5.2, height: 5.2)), with: .color(FellowTheme.basketGreen))
    }
}

private func updateHover(phase: HoverPhase, width: CGFloat, count: Int, hoveredIndex: Binding<Int?>) {
    switch phase {
    case let .active(loc):
        guard count >= 2, width > 0 else { return }
        let frac = max(0, min(1, loc.x / width))
        hoveredIndex.wrappedValue = Int((frac * CGFloat(count - 1)).rounded())
    case .ended:
        hoveredIndex.wrappedValue = nil
    }
}
