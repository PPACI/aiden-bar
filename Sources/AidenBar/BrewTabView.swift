import AidenCore
import SwiftUI

struct BrewTabView: View {
    @ObservedObject var app: AppState

    private let presets: [(label: String, ml: Int)] = [
        ("150", 150),
        ("300", 300),
        ("350", 350),
        ("600", 600),
        ("1L", 1000),
    ]

    var body: some View {
        VStack(spacing: 14) {
            // Circular Fellow OLED Dial with interactive rainbow ring
            FellowCircularDial(
                waterMl: Binding(
                    get: { app.selectedWaterMl },
                    set: { app.selectedWaterMl = $0 }
                ),
                profileTitle: app.selectedProfile?.title ?? "V60",
                ratioText: formatRatio(app.selectedProfile?.ratio ?? 18.0),
                profiles: app.profiles,
                selectedProfileId: Binding(
                    get: { app.selectedProfileId },
                    set: { app.selectedProfileId = $0 }
                )
            )
            .padding(.top, 2)

            // 5 rounded pill volume quick buttons (exact Variation F look)
            HStack(spacing: 7) {
                ForEach(presets, id: \.ml) { item in
                    let isSelected = app.selectedWaterMl == item.ml
                    Button {
                        app.selectedWaterMl = item.ml
                    } label: {
                        Text(item.label)
                            .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(isSelected ? FellowTheme.ink : FellowTheme.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .liquidGlassPill(selectedRainbow: isSelected)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Compact rounded glass safety sensor pills
            HStack(spacing: 6) {
                safetyChip(
                    dotColor: basketDotColor,
                    text: basketShortLabel
                )
                safetyChip(
                    dotColor: (app.device?.authoritativeLidClosed == true) ? FellowTheme.basketGreen : FellowTheme.heaterCoral,
                    text: (app.device?.authoritativeLidClosed == true) ? "Fermé" : "Ouvert"
                )
                safetyChip(
                    dotColor: (app.device?.authoritativeMissingWater == true) ? FellowTheme.heaterCoral : FellowTheme.pumpCyan,
                    text: (app.device?.authoritativeMissingWater == true) ? "Eau vide" : "Eau OK"
                )
            }

            if !app.safetyReasons.isEmpty && app.device != nil {
                Text(app.safetyReasons.joined(separator: " · "))
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(FellowTheme.heaterCoral)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }

            // Primary glossy dark pill CTA with subtle rainbow halo
            RainbowGlassCTA(
                title: app.isStartingBrew
                    ? "Démarrage..."
                    : "Lancer \(app.selectedWaterMl) ml",
                isLoading: app.isStartingBrew,
                isDisabled: !app.canStartBrew
            ) {
                Task { await app.startBrew() }
            }
        }
    }

    private var basketShortLabel: String {
        switch app.device?.basketKind ?? .none {
        case .singleServe: return "Panier vert"
        case .batch: return (app.device?.carafePresent == true) ? "Panier bleu" : "Carafe ?"
        case .none: return "Sans panier"
        }
    }

    private var basketDotColor: Color {
        switch app.device?.basketKind ?? .none {
        case .singleServe: return FellowTheme.basketGreen
        case .batch: return (app.device?.carafePresent == true) ? FellowTheme.basketBlue : FellowTheme.bloomAmber
        case .none: return FellowTheme.heaterCoral
        }
    }

    private func safetyChip(dotColor: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 6.5, height: 6.5)
                .shadow(color: dotColor.opacity(0.6), radius: 3)
            Text(text)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(FellowTheme.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .liquidGlassPill(selectedRainbow: false)
    }

    private func formatRatio(_ r: Double) -> String {
        r.truncatingRemainder(dividingBy: 1) == 0 ? "1:\(Int(r))" : String(format: "1:%.1f", r)
    }
}

/// Interactive circular Fellow Aiden OLED dial with glowing full-spectrum rainbow ring.
struct FellowCircularDial: View {
    @Binding var waterMl: Int
    let profileTitle: String
    let ratioText: String
    let profiles: [CoffeeProfile]
    @Binding var selectedProfileId: String

    private let minMl: Double = 150
    private let maxMl: Double = 1500
    private let dialSize: CGFloat = 178
    private let ringWidth: CGFloat = 14

    private var progress: Double {
        max(0, min(1, (Double(waterMl) - minMl) / (maxMl - minMl)))
    }

    private var thumbAngle: Angle {
        // Start from -90 deg (top) clockwise
        .degrees(-90 + progress * 360)
    }

    var body: some View {
        ZStack {
            // Soft outer rainbow glow behind the ring
            Circle()
                .stroke(FellowTheme.rainbowAngular, lineWidth: ringWidth + 4)
                .frame(width: dialSize, height: dialSize)
                .blur(radius: 10)
                .opacity(0.45)

            // Crisp full-spectrum rainbow ring
            Circle()
                .stroke(FellowTheme.rainbowAngular, lineWidth: ringWidth)
                .frame(width: dialSize, height: dialSize)

            // Glossy obsidian OLED center disc
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.19, green: 0.19, blue: 0.22),
                            Color(red: 0.08, green: 0.08, blue: 0.10),
                            Color(red: 0.04, green: 0.04, blue: 0.06),
                        ],
                        center: .top,
                        startRadius: 6,
                        endRadius: dialSize * 0.55
                    )
                )
                .frame(width: dialSize - ringWidth - 8, height: dialSize - ringWidth - 8)
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.32), Color.clear, Color.white.opacity(0.10)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color.black.opacity(0.28), radius: 10, y: 4)

            // Center OLED content: Profile menu + large bold volume
            VStack(spacing: 4) {
                Menu {
                    ForEach(profiles) { prof in
                        if let pid = prof.id {
                            Button {
                                selectedProfileId = pid
                            } label: {
                                let mark = pid == selectedProfileId ? "✓ " : ""
                                Text("\(mark)\(prof.title) (1:\(formatRatioNum(prof.ratio)))")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text("\(profileTitle) · \(ratioText)")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.78))
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.55))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.10), in: Capsule())
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(waterMl)")
                        .font(.system(size: 33, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("ml")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.82))
                }

                // Estimated coffee dose helper based on profile ratio
                if let ratio = profiles.first(where: { $0.id == selectedProfileId })?.ratio, ratio > 0 {
                    let grams = Double(waterMl) / ratio
                    Text(String(format: "~%.1f g café", grams))
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.52))
                }
            }
            .frame(maxWidth: dialSize - ringWidth - 26)

            // Interactive luminous white thumb dot on the rainbow ring
            Circle()
                .fill(Color.white)
                .frame(width: 15, height: 15)
                .shadow(color: Color.black.opacity(0.30), radius: 3, y: 1)
                .offset(
                    x: cos(thumbAngle.radians) * (dialSize / 2),
                    y: sin(thumbAngle.radians) * (dialSize / 2)
                )
        }
        .frame(width: dialSize + 22, height: dialSize + 22)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let center = CGPoint(x: (dialSize + 22) / 2, y: (dialSize + 22) / 2)
                    let dx = value.location.x - center.x
                    let dy = value.location.y - center.y
                    // Only adjust when dragging near the ring (outside center menu button)
                    guard hypot(dx, dy) > 48 else { return }
                    var angle = atan2(dy, dx) * 180 / .pi + 90
                    if angle < 0 { angle += 360 }
                    let rawMl = minMl + (angle / 360.0) * (maxMl - minMl)
                    let snapped = Int((rawMl / 25.0).rounded()) * 25
                    waterMl = max(150, min(1500, snapped))
                }
        )
    }

    private func formatRatioNum(_ r: Double) -> String {
        r.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(r))" : String(format: "%.1f", r)
    }
}
