import AidenCore
import AppKit
import SwiftUI

/// Renders pixel-exact Retina 2x showcase PNGs of the real compiled SwiftUI views
/// using realistic demo data (zero network calls, zero personal identifiers).
@MainActor
enum ShowcaseRenderer {
    static func run(outputDirectory: String) {
        let outDir = URL(fileURLWithPath: outputDirectory, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        } catch {
            fputs("Failed to create output dir: \(error)\n", stderr)
            exit(1)
        }

        let brewState = makeShowcaseState(tab: .brew)
        let profilesState = makeShowcaseState(tab: .profiles, expandV60: true)
        let liveState = makeShowcaseState(tab: .live, activeBrew: true)

        render(
            SingleShowcaseCard(app: brewState),
            to: outDir.appendingPathComponent("brew.png")
        )
        render(
            SingleShowcaseCard(app: profilesState),
            to: outDir.appendingPathComponent("profiles.png")
        )
        render(
            SingleShowcaseCard(app: liveState),
            to: outDir.appendingPathComponent("live.png")
        )
        render(
            HeroThreeUpShowcase(
                brewState: brewState,
                profilesState: profilesState,
                liveState: liveState
            ),
            to: outDir.appendingPathComponent("showcase.png")
        )

        print("Rendered showcase PNGs to \(outDir.path)")
    }

    static func runTwitterPack(outputDirectory: String) {
        let outDir = URL(fileURLWithPath: outputDirectory, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        } catch {
            fputs("Failed to create output dir: \(error)\n", stderr)
            exit(1)
        }

        let brewState = makeShowcaseState(tab: .brew)
        let profilesCompactState = makeShowcaseState(tab: .profiles, expandV60: true, singleExpandedOnly: true)
        let liveState = makeShowcaseState(tab: .live, activeBrew: true)

        render(
            TwitterHeroSlide(
                brewState: brewState,
                profilesState: profilesCompactState,
                liveState: liveState
            ),
            to: outDir.appendingPathComponent("01-hero.png")
        )
        render(
            TwitterFeatureSlide(
                eyebrow: "01 · REMOTE BREW",
                titleLine1: "Brew from",
                titleLine2: "your menu bar.",
                subtitle: "Pick a profile, dial your volume, and trigger Instant Brew in one click.",
                bullets: [
                    ("dial.medium.fill", "Circular OLED dial", "150–1500 ml with live coffee weight"),
                    ("checkmark.shield.fill", "Live hardware sensors", "Basket, lid & water tank safety checks"),
                    ("lock.fill", "Local-only security", "Direct to Fellow API · Keychain tokens"),
                ],
                footerBadge: nil,
                popoverScale: 1.0,
                app: brewState
            ),
            to: outDir.appendingPathComponent("02-brew.png")
        )
        render(
            TwitterFeatureSlide(
                eyebrow: "02 · BREW PROFILES",
                titleLine1: "Tune every pulse.",
                titleLine2: "See the curve.",
                subtitle: "Create, duplicate, and fine-tune custom recipes straight on your Aiden.",
                bullets: [
                    ("waveform.path.ecg", "Live thermal curve", "Bloom & step-down pulse temperatures"),
                    ("slider.horizontal.3", "API-safe validation", "Enforces Fellow rules before saving"),
                    ("bolt.fill", "One-click switch", "Jump from any recipe to Instant Brew"),
                ],
                footerBadge: nil,
                popoverScale: 0.96,
                app: profilesCompactState
            ),
            to: outDir.appendingPathComponent("03-profiles.png")
        )
        render(
            TwitterFeatureSlide(
                eyebrow: "03 · LIVE TELEMETRY",
                titleLine1: "Watch the brew",
                titleLine2: "unfold live.",
                subtitle: "Grafana-inspired curves polled every 2 seconds — strictly while open.",
                bullets: [
                    ("thermometer.medium", "Phase & temp trace", "Bloom, pulses & hover crosshair readout"),
                    ("flame.fill", "Heater & pump bursts", "Real-time actuator duty cycles"),
                    ("memorychip", "Zero background load", "In-memory buffer, no disk history"),
                ],
                footerBadge: "Open Source · MIT · github.com/PPACI/aiden-bar",
                popoverScale: 1.0,
                app: liveState
            ),
            to: outDir.appendingPathComponent("04-live.png")
        )

        print("Rendered Twitter 16:9 pack to \(outDir.path)")
    }

    private static func render<V: View>(_ view: V, to url: URL) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2.0
        guard let nsImage = renderer.nsImage,
              let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:])
        else {
            fputs("Failed to render \(url.lastPathComponent)\n", stderr)
            exit(1)
        }
        do {
            try png.write(to: url)
            print("  wrote \(url.lastPathComponent) (\(rep.pixelsWide)x\(rep.pixelsHigh))")
        } catch {
            fputs("Failed writing \(url.path): \(error)\n", stderr)
            exit(1)
        }
    }

    private static func makeShowcaseState(
        tab: MainTab,
        expandV60: Bool = false,
        singleExpandedOnly: Bool = false,
        activeBrew: Bool = false
    ) -> AppState {
        let app = AppState(client: FellowAPIClient(), autoBootstrap: false)
        let v60 = CoffeeProfile(
            id: "p0",
            title: "V60",
            ratio: 18.0,
            bloomEnabled: true,
            bloomRatio: 2.5,
            bloomDuration: 40,
            bloomTemperature: 94.0,
            overallTemperature: 91.0,
            ssPulsesEnabled: true,
            ssPulsesNumber: 3,
            ssPulsesInterval: 25,
            ssPulseTemperatures: [93.0, 91.0, 88.0],
            batchPulsesEnabled: true,
            batchPulsesNumber: 3,
            batchPulsesInterval: 30,
            batchPulseTemperatures: [92.5, 90.5, 88.0],
            folder: "Custom",
            isDefaultProfile: false
        )
        let dark = CoffeeProfile(
            id: "plocal2",
            title: "Dark Roast",
            ratio: 16.0,
            bloomEnabled: true,
            bloomRatio: 2.0,
            bloomDuration: 30,
            bloomTemperature: 99.0,
            overallTemperature: 85.0,
            ssPulsesEnabled: true,
            ssPulsesNumber: 3,
            ssPulsesInterval: 23,
            ssPulseTemperatures: [85.0, 85.0, 85.0],
            batchPulsesEnabled: true,
            batchPulsesNumber: 1,
            batchPulsesInterval: 30,
            batchPulseTemperatures: [85.0],
            folder: "Fellow",
            isDefaultProfile: true
        )
        let medium = CoffeeProfile(
            id: "plocal1",
            title: "Medium Roast",
            ratio: 16.0,
            bloomEnabled: true,
            bloomRatio: 2.0,
            bloomDuration: 30,
            bloomTemperature: 96.0,
            overallTemperature: 96.0,
            ssPulsesEnabled: true,
            ssPulsesNumber: 3,
            ssPulsesInterval: 23,
            ssPulseTemperatures: [96.0, 96.0, 96.0],
            batchPulsesEnabled: true,
            batchPulsesNumber: 1,
            batchPulsesInterval: 30,
            batchPulseTemperatures: [96.0],
            folder: "Fellow",
            isDefaultProfile: true
        )
        let light = CoffeeProfile(
            id: "plocal0",
            title: "Light Roast",
            ratio: 17.0,
            bloomEnabled: true,
            bloomRatio: 3.0,
            bloomDuration: 45,
            bloomTemperature: 99.0,
            overallTemperature: 99.0,
            ssPulsesEnabled: true,
            ssPulsesNumber: 3,
            ssPulsesInterval: 23,
            ssPulseTemperatures: [99.0, 99.0, 99.0],
            batchPulsesEnabled: true,
            batchPulsesNumber: 1,
            batchPulsesInterval: 30,
            batchPulseTemperatures: [99.0],
            folder: "Fellow",
            isDefaultProfile: true
        )

        app.isAuthenticated = true
        if expandV60 {
            app.profiles = singleExpandedOnly ? [v60] : [v60, dark]
        } else {
            app.profiles = [v60, dark, medium, light]
        }
        app.selectedProfileId = "p0"
        app.selectedWaterMl = 350
        app.device = makeDemoDevice(
            phaseCode: activeBrew ? "p3" : nil,
            heaterOn: activeBrew,
            pumpOn: activeBrew,
            version: activeBrew ? 388 : 394
        )
        app.selectedTab = tab

        if expandV60 {
            app.expandedProfileId = "p0"
            app.editingProfile = v60
        }

        if activeBrew {
            app.isLivePolling = true
            let baseDate = Date(timeIntervalSince1970: 1_797_240_140)
            // Authentic Fellow Aiden V60 brew curve (Bloom 40s + 3 pulses with real heater/pump duty cycles)
            var samples: [TelemetrySample] = []
            for step in 0...72 {
                let sec = Double(step * 2) // 0s..144s
                let phaseCode: String?
                let on: Bool
                let ver: Int
                switch sec {
                case ..<14:
                    phaseCode = nil; on = false; ver = 370
                case 14..<20:
                    phaseCode = "b"; on = true; ver = 376
                case 20..<60:
                    phaseCode = "b"; on = false; ver = 378
                case 60..<74:
                    phaseCode = "p1"; on = true; ver = 380
                case 74..<100:
                    phaseCode = "p1"; on = false; ver = 382
                case 100..<108:
                    phaseCode = "p2"; on = true; ver = 384
                case 108..<134:
                    phaseCode = "p2"; on = false; ver = 386
                default:
                    phaseCode = "p3"; on = true; ver = 388
                }
                let dev = makeDemoDevice(phaseCode: phaseCode, heaterOn: on, pumpOn: on, version: ver)
                samples.append(TelemetrySample(timestamp: baseDate.addingTimeInterval(sec), device: dev, activeProfile: v60))
            }
            app.liveSamples = samples
            app.hoveredSampleIndex = 34 // crisp hovered readout inside Pulse 1 (93°)
        }

        return app
    }

    private static func makeDemoDevice(phaseCode: String?, heaterOn: Bool, pumpOn: Bool, version: Int) -> DeviceState {
        let stateJSON: String
        if let code = phaseCode {
            stateJSON = """
            {"value":"\(code)","error":null,"lid_closed":true,"missing_water":false,"carafe_present":false,"shower_head_present":true,"single_brew_basket_present":true,"batch_brew_basket_present":false}
            """
        } else {
            stateJSON = "null"
        }
        let json = """
        {
          "id": "demo-aiden",
          "displayName": "Aiden",
          "firmwareVersion": "1.5.16",
          "isConnected": true,
          "brewing": \(phaseCode != nil),
          "doBrew": false,
          "heaterOn": \(heaterOn),
          "pumpOn": \(pumpOn),
          "cleaning": false,
          "rinsing": false,
          "lidClosed": true,
          "carafePresent": false,
          "singleBrewBasketPresent": true,
          "batchBrewBasketPresent": false,
          "showerHeadPresent": false,
          "missingWater": false,
          "ibSelectedProfileId": "p0",
          "ibWaterQuantity": 350,
          "totalBrewingCycles": 15,
          "totalWaterVolumeL": 8511,
          "version": \(version),
          "state": \(stateJSON)
        }
        """
        return try! JSONDecoder().decode(DeviceState.self, from: Data(json.utf8))
    }
}

private struct DaylightWallpaperBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.86, green: 0.92, blue: 0.99),
                    Color(red: 0.95, green: 0.94, blue: 0.98),
                    Color(red: 0.88, green: 0.94, blue: 0.97),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Soft luminous pastel sky/pearl waves so glass translucency shines cleanly
            Circle()
                .fill(Color(red: 0.45, green: 0.72, blue: 1.00).opacity(0.42))
                .frame(width: 560, height: 560)
                .blur(radius: 90)
                .offset(x: -290, y: -150)

            Circle()
                .fill(Color(red: 1.00, green: 0.68, blue: 0.56).opacity(0.36))
                .frame(width: 500, height: 500)
                .blur(radius: 95)
                .offset(x: 270, y: 170)

            Circle()
                .fill(Color(red: 0.48, green: 0.88, blue: 0.80).opacity(0.34))
                .frame(width: 460, height: 460)
                .blur(radius: 85)
                .offset(x: 30, y: 140)

            Circle()
                .fill(Color(red: 0.74, green: 0.62, blue: 1.00).opacity(0.28))
                .frame(width: 440, height: 440)
                .blur(radius: 90)
                .offset(x: 220, y: -180)
        }
    }
}

private struct ShowcasePanelFrame: View {
    @ObservedObject var app: AppState

    var body: some View {
        PopoverRootView(app: app)
            .environment(\.isShowcaseRender, true)
            .shadow(color: Color.black.opacity(0.14), radius: 26, y: 14)
            .shadow(color: Color.black.opacity(0.05), radius: 4, y: 2)
    }
}

private struct SingleShowcaseCard: View {
    @ObservedObject var app: AppState

    var body: some View {
        ZStack {
            DaylightWallpaperBackdrop()
            ShowcasePanelFrame(app: app)
                .padding(44)
        }
        .fixedSize()
    }
}

private struct HeroThreeUpShowcase: View {
    @ObservedObject var brewState: AppState
    @ObservedObject var profilesState: AppState
    @ObservedObject var liveState: AppState

    var body: some View {
        ZStack(alignment: .top) {
            DaylightWallpaperBackdrop()

            VStack(spacing: 0) {
                // Minimal macOS menu bar strip
                HStack(spacing: 14) {
                    Image(systemName: "apple.logo")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text("AidenBar")
                        .font(.system(size: 12, weight: .bold))
                    Spacer()
                    HStack(spacing: 12) {
                        ZStack {
                            Capsule()
                                .fill(Color.black.opacity(0.10))
                                .frame(width: 34, height: 20)
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        Image(systemName: "wifi")
                            .font(.system(size: 11.5, weight: .medium))
                        Text("10:24")
                            .font(.system(size: 11.5, weight: .semibold))
                            .monospacedDigit()
                    }
                }
                .foregroundStyle(FellowTheme.ink)
                .padding(.horizontal, 18)
                .frame(height: 28)
                .background(Color.white.opacity(0.55))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color.black.opacity(0.06)).frame(height: 0.5)
                }

                // Title header
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("AidenBar")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(FellowTheme.ink)
                        Text("Native macOS menu bar app for Fellow Aiden · SwiftUI · Liquid Glass")
                            .font(.system(size: 13.5, weight: .medium, design: .rounded))
                            .foregroundStyle(FellowTheme.inkSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 44)
                .padding(.top, 26)
                .padding(.bottom, 22)

                // Three real SwiftUI popovers side-by-side
                HStack(alignment: .top, spacing: 28) {
                    ShowcasePanelFrame(app: brewState)
                    ShowcasePanelFrame(app: profilesState)
                    ShowcasePanelFrame(app: liveState)
                }
                .padding(.horizontal, 44)
                .padding(.bottom, 42)
            }
        }
        .frame(width: 1212)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - 16:9 X / Twitter Launch Pack (1200x675 pt @ 2x = 2400x1350 px)

private struct TwitterHeroSlide: View {
    @ObservedObject var brewState: AppState
    @ObservedObject var profilesState: AppState
    @ObservedObject var liveState: AppState

    var body: some View {
        ZStack(alignment: .top) {
            DaylightWallpaperBackdrop()

            VStack(spacing: 0) {
                // Minimal macOS menu bar
                HStack(spacing: 14) {
                    Image(systemName: "apple.logo")
                        .font(.system(size: 12, weight: .semibold))
                    Text("AidenBar")
                        .font(.system(size: 11.5, weight: .bold))
                    Spacer()
                    HStack(spacing: 12) {
                        ZStack {
                            Capsule()
                                .fill(Color.black.opacity(0.10))
                                .frame(width: 34, height: 19)
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        Image(systemName: "wifi")
                            .font(.system(size: 11, weight: .medium))
                        Text("08:30")
                            .font(.system(size: 11, weight: .semibold))
                            .monospacedDigit()
                    }
                }
                .foregroundStyle(FellowTheme.ink)
                .padding(.horizontal, 18)
                .frame(height: 26)
                .background(Color.white.opacity(0.58))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color.black.opacity(0.06)).frame(height: 0.5)
                }

                // Centered editorial header
                VStack(spacing: 6) {
                    HStack(spacing: 10) {
                        Text("AidenBar")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(FellowTheme.ink)

                        HStack(spacing: 6) {
                            TwitterMetaChip(label: "SwiftUI")
                            TwitterMetaChip(label: "Liquid Glass")
                            TwitterMetaChip(label: "Open Source · MIT")
                        }
                    }

                    Text("Control your Fellow Aiden directly from the macOS menu bar.")
                        .font(.system(size: 14.5, weight: .medium, design: .rounded))
                        .foregroundStyle(FellowTheme.inkSecondary)
                }
                .padding(.top, 18)
                .padding(.bottom, 10)

                // Three live-compiled SwiftUI panels scaled cleanly into the 16:9 frame
                HStack(alignment: .center, spacing: 26) {
                    ShowcasePanelFrame(app: brewState)
                    ShowcasePanelFrame(app: profilesState)
                    ShowcasePanelFrame(app: liveState)
                }
                .scaleEffect(0.84)
                .frame(height: 516)
            }
        }
        .frame(width: 1200, height: 675)
        .clipped()
    }
}

private struct TwitterFeatureSlide: View {
    let eyebrow: String
    let titleLine1: String
    let titleLine2: String
    let subtitle: String
    let bullets: [(icon: String, title: String, detail: String)]
    let footerBadge: String?
    let popoverScale: CGFloat
    @ObservedObject var app: AppState

    var body: some View {
        ZStack {
            DaylightWallpaperBackdrop()

            HStack(spacing: 56) {
                // Left editorial column
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(FellowTheme.rainbowAngular)
                            .frame(width: 11, height: 11)
                        Text(eyebrow)
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(FellowTheme.inkSecondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.76), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.95), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.04), radius: 4, y: 1)

                    VStack(alignment: .leading, spacing: -2) {
                        Text(titleLine1)
                        Text(titleLine2)
                    }
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(FellowTheme.ink)
                    .padding(.top, 18)

                    Text(subtitle)
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(FellowTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 12)
                        .padding(.bottom, 26)

                    VStack(spacing: 11) {
                        ForEach(bullets, id: \.title) { item in
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(Color.white.opacity(0.92))
                                        .frame(width: 36, height: 36)
                                        .shadow(color: Color.black.opacity(0.05), radius: 3, y: 1)
                                    Image(systemName: item.icon)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(FellowTheme.ink)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.system(size: 14.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(FellowTheme.ink)
                                    Text(item.detail)
                                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                        .foregroundStyle(FellowTheme.inkSecondary)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(Color.white.opacity(0.66), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.90), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.035), radius: 6, y: 2)
                        }
                    }

                    if let badge = footerBadge {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(FellowTheme.rainbowAngular)
                                .frame(width: 10, height: 10)
                            Text(badge)
                                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(FellowTheme.obsidian, in: Capsule())
                        .shadow(color: Color.black.opacity(0.16), radius: 10, y: 4)
                        .padding(.top, 20)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(FellowTheme.inkSecondary)
                            Text("AidenBar · github.com/PPACI/aiden-bar")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(FellowTheme.inkSecondary)
                        }
                        .padding(.top, 22)
                    }
                }
                .frame(width: 530, alignment: .leading)

                // Right live-compiled SwiftUI popover
                ShowcasePanelFrame(app: app)
                    .scaleEffect(popoverScale)
                    .frame(width: 356, height: 590)
            }
            .padding(.horizontal, 84)
        }
        .frame(width: 1200, height: 675)
        .clipped()
    }
}

private struct TwitterMetaChip: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(FellowTheme.inkSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.72), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.95), lineWidth: 0.9))
    }
}
