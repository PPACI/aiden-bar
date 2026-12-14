import SwiftUI

enum FellowTheme {
    // Variation F full-spectrum Fellow Aiden rainbow stops
    static let rainbowColors: [Color] = [
        Color(red: 1.00, green: 0.37, blue: 0.49), // coral pink
        Color(red: 1.00, green: 0.60, blue: 0.22), // tangerine
        Color(red: 0.96, green: 0.78, blue: 0.26), // warm gold
        Color(red: 0.16, green: 0.79, blue: 0.45), // emerald
        Color(red: 0.08, green: 0.72, blue: 0.85), // sky cyan
        Color(red: 0.50, green: 0.38, blue: 0.98), // electric violet
        Color(red: 1.00, green: 0.37, blue: 0.49), // wrap seamlessly
    ]

    static let linearRainbowColors: [Color] = [
        Color(red: 1.00, green: 0.37, blue: 0.49),
        Color(red: 1.00, green: 0.63, blue: 0.24),
        Color(red: 0.16, green: 0.79, blue: 0.45),
        Color(red: 0.08, green: 0.72, blue: 0.85),
        Color(red: 0.52, green: 0.38, blue: 0.98),
    ]

    static var rainbowAngular: AngularGradient {
        AngularGradient(
            gradient: Gradient(colors: rainbowColors),
            center: .center,
            startAngle: .degrees(-90),
            endAngle: .degrees(270)
        )
    }

    static var rainbowLinear: LinearGradient {
        LinearGradient(
            colors: linearRainbowColors,
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static let obsidian = Color(red: 0.09, green: 0.09, blue: 0.11)
    static let ink = Color(red: 0.10, green: 0.10, blue: 0.12)
    static let inkSecondary = Color(red: 0.34, green: 0.34, blue: 0.39)
    static let inkMuted = Color(red: 0.46, green: 0.46, blue: 0.52)

    static let basketGreen = Color(red: 0.09, green: 0.64, blue: 0.32)
    static let basketBlue = Color(red: 0.12, green: 0.45, blue: 0.90)
    static let heaterCoral = Color(red: 0.95, green: 0.28, blue: 0.36)
    static let pumpCyan = Color(red: 0.06, green: 0.66, blue: 0.88)
    static let shadowIndigo = Color(red: 0.46, green: 0.37, blue: 0.95)
    static let bloomAmber = Color(red: 0.96, green: 0.46, blue: 0.34)
    static let dripViolet = Color(red: 0.55, green: 0.36, blue: 0.96)
}

private struct ShowcaseRenderKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var isShowcaseRender: Bool {
        get { self[ShowcaseRenderKey.self] }
        set { self[ShowcaseRenderKey.self] = newValue }
    }
}

private struct LiquidGlassPanelModifier: ViewModifier {
    @Environment(\.isShowcaseRender) private var isShowcaseRender
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if isShowcaseRender {
            content
                .background(
                    ZStack {
                        shape.fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.64), Color.white.opacity(0.50)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        shape.fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.38), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                    }
                )
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), Color.white.opacity(0.42)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
                )
                .overlay(
                    shape.strokeBorder(Color.black.opacity(0.07), lineWidth: 0.5)
                )
        } else if #available(macOS 26.0, *) {
            content
                .glassEffect(.regular.tint(Color.white.opacity(0.16)), in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.75), Color.white.opacity(0.22)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                )
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .background(Color.white.opacity(0.20), in: shape)
                .overlay(
                    shape.strokeBorder(Color.white.opacity(0.60), lineWidth: 1)
                )
        }
    }
}

private struct LiquidGlassCardModifier: ViewModifier {
    @Environment(\.isShowcaseRender) private var isShowcaseRender
    let cornerRadius: CGFloat
    let tintWhite: Double

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if isShowcaseRender {
            content
                .background(
                    shape.fill(Color.white.opacity(min(0.82, 0.50 + tintWhite)))
                )
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), Color.white.opacity(0.40)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.0
                    )
                )
                .overlay(
                    shape.strokeBorder(Color.black.opacity(0.055), lineWidth: 0.5)
                )
                .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
        } else if #available(macOS 26.0, *) {
            content
                .glassEffect(.clear.tint(Color.white.opacity(tintWhite)), in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.72), Color.white.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
                )
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .background(Color.white.opacity(tintWhite), in: shape)
                .overlay(
                    shape.strokeBorder(Color.white.opacity(0.55), lineWidth: 0.9)
                )
        }
    }
}

private struct LiquidGlassPillModifier: ViewModifier {
    @Environment(\.isShowcaseRender) private var isShowcaseRender
    let selectedRainbow: Bool

    func body(content: Content) -> some View {
        let shape = Capsule(style: .continuous)
        if isShowcaseRender {
            content
                .background(
                    shape.fill(Color.white.opacity(selectedRainbow ? 0.90 : 0.62))
                )
                .overlay(
                    Group {
                        if selectedRainbow {
                            shape.strokeBorder(FellowTheme.rainbowLinear, lineWidth: 1.8)
                        } else {
                            shape.strokeBorder(Color.white.opacity(0.88), lineWidth: 1.0)
                                .overlay(shape.strokeBorder(Color.black.opacity(0.065), lineWidth: 0.5))
                        }
                    }
                )
                .shadow(color: Color.black.opacity(selectedRainbow ? 0.06 : 0.03), radius: 3, y: 1)
        } else if #available(macOS 26.0, *) {
            content
                .glassEffect(.clear.tint(Color.white.opacity(selectedRainbow ? 0.34 : 0.14)), in: shape)
                .overlay(
                    Group {
                        if selectedRainbow {
                            shape.strokeBorder(FellowTheme.rainbowLinear, lineWidth: 1.8)
                        } else {
                            shape.strokeBorder(Color.white.opacity(0.62), lineWidth: 0.9)
                        }
                    }
                )
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .background(Color.white.opacity(selectedRainbow ? 0.42 : 0.18), in: shape)
                .overlay(
                    Group {
                        if selectedRainbow {
                            shape.strokeBorder(FellowTheme.rainbowLinear, lineWidth: 1.8)
                        } else {
                            shape.strokeBorder(Color.white.opacity(0.58), lineWidth: 0.9)
                        }
                    }
                )
        }
    }
}

extension View {
    /// Outer floating panel Liquid Glass container (macOS 26+ native `.glassEffect`, `.ultraThinMaterial` fallback).
    func liquidGlassPanel(cornerRadius: CGFloat = 24) -> some View {
        modifier(LiquidGlassPanelModifier(cornerRadius: cornerRadius))
    }

    /// Inner card Liquid Glass using `.clear` on macOS 26+ so backdrop translucency shines through.
    func liquidGlassCard(cornerRadius: CGFloat = 20, tintWhite: Double = 0.14) -> some View {
        modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, tintWhite: tintWhite))
    }

    func liquidGlassPill(selectedRainbow: Bool = false) -> some View {
        modifier(LiquidGlassPillModifier(selectedRainbow: selectedRainbow))
    }
}

struct RainbowGlassCTA: View {
    let title: String
    let isLoading: Bool
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Capsule(style: .continuous)
                    .fill(FellowTheme.rainbowLinear)
                    .blur(radius: isDisabled ? 0 : 7)
                    .opacity(isDisabled ? 0 : 0.42)
                    .offset(y: 2)

                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isDisabled
                                ? [Color(white: 0.45), Color(white: 0.38)]
                                : [Color(red: 0.16, green: 0.16, blue: 0.19), Color(red: 0.08, green: 0.08, blue: 0.10)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                isDisabled
                                    ? AnyShapeStyle(Color.white.opacity(0.2))
                                    : AnyShapeStyle(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.35), Color.clear, Color.white.opacity(0.18)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    ),
                                lineWidth: 1
                            )
                    )

                HStack(spacing: 8) {
                    if isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    }
                    if !title.isEmpty {
                        Text(title)
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
            }
            .frame(height: 42)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || isLoading)
    }
}
