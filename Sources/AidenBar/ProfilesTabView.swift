import AidenCore
import SwiftUI

struct ProfilesTabView: View {
    @Environment(\.isShowcaseRender) private var isShowcaseRender
    @ObservedObject var app: AppState

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Spacer()
                Button {
                    app.beginCreateProfile()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text("Nouveau")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(FellowTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .liquidGlassPill(selectedRainbow: false)
                }
                .buttonStyle(.plain)
            }

            if isShowcaseRender {
                profilesListContent
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    profilesListContent
                }
                .frame(maxHeight: 370)
            }
        }
    }

    private var profilesListContent: some View {
        VStack(spacing: 8) {
            if app.isCreatingNewProfile, app.editingProfile != nil {
                ProfileEditorCard(app: app, isReadOnly: false)
            }

            ForEach(app.profiles) { profile in
                let isExpanded = !app.isCreatingNewProfile && app.expandedProfileId == profile.id
                if isExpanded, app.editingProfile != nil {
                    ProfileEditorCard(app: app, isReadOnly: !profile.isEditable)
                } else {
                    ProfileRowCard(
                        profile: profile,
                        isSelectedForBrew: profile.id == app.selectedProfileId,
                        onTap: { app.toggleExpand(profile) },
                        onSelectForBrew: {
                            if let pid = profile.id {
                                app.selectedProfileId = pid
                                app.selectedTab = .brew
                            }
                        }
                    )
                }
            }
        }
        .padding(.vertical, 2)
    }
}

private struct ProfileRowCard: View {
    let profile: CoffeeProfile
    let isSelectedForBrew: Bool
    let onTap: () -> Void
    let onSelectForBrew: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            profileBadgeDot

            VStack(alignment: .leading, spacing: 2) {
                Text(profile.title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(FellowTheme.ink)
                    .lineLimit(1)
                    .help(profile.title)

                Text(summaryLine)
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(FellowTheme.inkMuted)
                    .lineLimit(1)
                    .help(summaryLine)
            }

            Spacer()

            Button(action: onSelectForBrew) {
                Image(systemName: isSelectedForBrew ? "checkmark.circle.fill" : "play.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(isSelectedForBrew ? FellowTheme.basketGreen : FellowTheme.inkSecondary)
            }
            .buttonStyle(.plain)
            .help(isSelectedForBrew ? "Sélectionné" : "Sélectionner")

            Image(systemName: "chevron.right")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(FellowTheme.inkMuted)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .liquidGlassCard(cornerRadius: 16, tintWhite: 0.18)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture(perform: onTap)
    }

    @ViewBuilder
    private var profileBadgeDot: some View {
        if profile.folder == "Custom" {
            Circle()
                .fill(FellowTheme.rainbowAngular)
                .frame(width: 18, height: 18)
                .shadow(color: FellowTheme.bloomAmber.opacity(0.35), radius: 3)
        } else if profile.title.localizedCaseInsensitiveContains("Dark") {
            Circle().fill(Color(red: 0.22, green: 0.14, blue: 0.10)).frame(width: 18, height: 18)
        } else if profile.title.localizedCaseInsensitiveContains("Medium") {
            Circle().fill(Color(red: 0.48, green: 0.30, blue: 0.18)).frame(width: 18, height: 18)
        } else if profile.title.localizedCaseInsensitiveContains("Light") {
            Circle().fill(Color(red: 0.72, green: 0.50, blue: 0.30)).frame(width: 18, height: 18)
        } else if profile.title.localizedCaseInsensitiveContains("Cold") {
            Circle().fill(FellowTheme.pumpCyan).frame(width: 18, height: 18)
        } else {
            Circle().fill(FellowTheme.shadowIndigo.opacity(0.85)).frame(width: 18, height: 18)
        }
    }

    private var summaryLine: String {
        let ratio = profile.ratio.truncatingRemainder(dividingBy: 1) == 0
            ? "1:\(Int(profile.ratio))"
            : String(format: "1:%.1f", profile.ratio)
        if profile.ssPulseTemperatures.isEmpty {
            return "\(ratio) · \(formatTemp(profile.bloomTemperature))°"
        }
        let temps = profile.ssPulseTemperatures.map { formatTemp($0) }.joined(separator: "→")
        return "\(ratio) · \(formatTemp(profile.bloomTemperature))° → \(temps)°"
    }

    private func formatTemp(_ t: Double) -> String {
        t.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(t))" : String(format: "%.1f", t)
    }
}

private struct ProfileEditorCard: View {
    @Environment(\.isShowcaseRender) private var isShowcaseRender
    @ObservedObject var app: AppState
    let isReadOnly: Bool

    private var draft: CoffeeProfile {
        app.editingProfile ?? CoffeeProfile(title: "", ratio: 18.0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(FellowTheme.rainbowAngular)
                    .frame(width: 18, height: 18)

                if isReadOnly {
                    Text(draft.title)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                        .lineLimit(1)
                        .help(draft.title)
                } else if isShowcaseRender {
                    Text(draft.title)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(Color.black.opacity(0.08), lineWidth: 0.6)
                        )
                } else {
                    TextField("Nom du profil", text: binding(\.title))
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 8))
                }

                Spacer()

                Button {
                    app.cancelEdit()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(FellowTheme.inkMuted)
                }
                .buttonStyle(.plain)
                .help("Fermer")
            }

            HStack(spacing: 7) {
                pillStepper(
                    label: "Ratio",
                    value: formatRatio(draft.ratio),
                    disabled: isReadOnly,
                    onDec: { update { $0.ratio = max(14.0, $0.ratio - 0.5) } },
                    onInc: { update { $0.ratio = min(20.0, $0.ratio + 0.5) } }
                )
                pillStepper(
                    label: "Bloom",
                    value: "\(draft.bloomDuration)s",
                    disabled: isReadOnly,
                    onDec: { update { $0.bloomDuration = max(5, $0.bloomDuration - 5) } },
                    onInc: { update { $0.bloomDuration = min(120, $0.bloomDuration + 5) } }
                )
            }

            HStack(spacing: 7) {
                pillStepper(
                    label: "Temp.",
                    value: "\(formatTemp(draft.bloomTemperature))°",
                    disabled: isReadOnly,
                    onDec: { update { $0.bloomTemperature = max(50.0, $0.bloomTemperature - 0.5) } },
                    onInc: { update { $0.bloomTemperature = min(99.0, $0.bloomTemperature + 0.5) } }
                )
                pillStepper(
                    label: "Intervalle",
                    value: "\(draft.ssPulsesInterval)s",
                    disabled: isReadOnly,
                    onDec: { update { $0.ssPulsesInterval = max(5, $0.ssPulsesInterval - 5) } },
                    onInc: { update { $0.ssPulsesInterval = min(60, $0.ssPulsesInterval + 5) } }
                )
            }

            // Luminous Rainbow Step-Down Temperature Curve
            VStack(alignment: .leading, spacing: 5) {
                Text(tempCurveCaption)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(FellowTheme.ink)
                    .lineLimit(1)
                    .help(tempCurveCaption)

                RainbowThermalCurveCanvas(
                    temperatures: [draft.bloomTemperature] + draft.ssPulseTemperatures,
                    labels: ["B"] + draft.ssPulseTemperatures.indices.map { "P\($0 + 1)" }
                )
                .frame(height: 88)
            }
            .padding(10)
            .background(Color.white.opacity(0.28), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.60), lineWidth: 0.9)
            )

            if !draft.ssPulseTemperatures.isEmpty || !isReadOnly {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Pulses")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(FellowTheme.inkSecondary)
                        Spacer()
                        if !isReadOnly {
                            HStack(spacing: 6) {
                                Button {
                                    update { p in
                                        guard p.ssPulsesNumber > 1 else { return }
                                        p.ssPulsesNumber -= 1
                                        p.ssPulseTemperatures = Array(p.ssPulseTemperatures.prefix(p.ssPulsesNumber))
                                    }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(FellowTheme.inkSecondary)
                                }
                                .buttonStyle(.plain)
                                .help("Retirer un pulse")

                                Button {
                                    update { p in
                                        guard p.ssPulsesNumber < 6 else { return }
                                        p.ssPulsesNumber += 1
                                        let last = p.ssPulseTemperatures.last ?? 90.0
                                        p.ssPulseTemperatures.append(max(50.0, last - 1.0))
                                    }
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(FellowTheme.ink)
                                }
                                .buttonStyle(.plain)
                                .help("Ajouter un pulse")
                            }
                        }
                    }

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 7),
                            GridItem(.flexible(), spacing: 7),
                        ],
                        spacing: 7
                    ) {
                        ForEach(Array(draft.ssPulseTemperatures.enumerated()), id: \.offset) { idx, temp in
                            pillStepper(
                                label: "P\(idx + 1)",
                                value: "\(formatTemp(temp))°",
                                disabled: isReadOnly,
                                onDec: {
                                    update { p in
                                        guard idx < p.ssPulseTemperatures.count else { return }
                                        p.ssPulseTemperatures[idx] = max(50.0, p.ssPulseTemperatures[idx] - 0.5)
                                    }
                                },
                                onInc: {
                                    update { p in
                                        guard idx < p.ssPulseTemperatures.count else { return }
                                        p.ssPulseTemperatures[idx] = min(99.0, p.ssPulseTemperatures[idx] + 0.5)
                                    }
                                }
                            )
                        }
                    }
                }
            }

            if let err = app.editorError {
                Text(err)
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(FellowTheme.heaterCoral)
                    .fixedSize(horizontal: false, vertical: true)
                    .help(err)
            }

            if isReadOnly {
                Button {
                    app.beginCreateProfile(basedOn: draft)
                } label: {
                    Text("Dupliquer")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(FellowTheme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .liquidGlassPill(selectedRainbow: true)
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 8) {
                    if !app.isCreatingNewProfile, draft.id != nil {
                        Button {
                            Task { await app.deleteProfile(draft) }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(FellowTheme.heaterCoral)
                                .frame(width: 38, height: 38)
                                .liquidGlassPill(selectedRainbow: false)
                        }
                        .buttonStyle(.plain)
                        .help("Supprimer")
                    }

                    RainbowGlassCTA(
                        title: app.isSavingProfile ? "" : "Enregistrer",
                        isLoading: app.isSavingProfile,
                        isDisabled: false
                    ) {
                        Task { await app.saveEditingProfile() }
                    }
                }
            }
        }
        .padding(14)
        .liquidGlassCard(cornerRadius: 20, tintWhite: 0.24)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(FellowTheme.rainbowLinear.opacity(0.65), lineWidth: 1.4)
        )
    }

    private var tempCurveCaption: String {
        let all = [draft.bloomTemperature] + draft.ssPulseTemperatures
        return all.map { "\(formatTemp($0))°" }.joined(separator: " → ")
    }

    private func binding<T>(_ keyPath: WritableKeyPath<CoffeeProfile, T>) -> Binding<T> {
        Binding(
            get: { draft[keyPath: keyPath] },
            set: { newVal in
                var copy = draft
                copy[keyPath: keyPath] = newVal
                app.editingProfile = copy
            }
        )
    }

    private func update(_ mutate: (inout CoffeeProfile) -> Void) {
        var copy = draft
        mutate(&copy)
        app.editingProfile = copy
    }

    private func pillStepper(
        label: String,
        value: String,
        disabled: Bool,
        onDec: @escaping () -> Void,
        onInc: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .foregroundStyle(FellowTheme.inkMuted)
                .lineLimit(1)
            Spacer(minLength: 4)
            if !disabled {
                Button(action: onDec) {
                    Text("−")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.inkSecondary)
                        .frame(width: 18, height: 18)
                }
                .buttonStyle(.plain)
            }
            Text(value)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(FellowTheme.ink)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            if !disabled {
                Button(action: onInc) {
                    Text("+")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(FellowTheme.inkSecondary)
                        .frame(width: 18, height: 18)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .liquidGlassPill(selectedRainbow: false)
    }

    private func formatRatio(_ r: Double) -> String {
        r.truncatingRemainder(dividingBy: 1) == 0 ? "1:\(Int(r))" : String(format: "1:%.1f", r)
    }

    private func formatTemp(_ t: Double) -> String {
        t.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(t))" : String(format: "%.1f", t)
    }
}

struct RainbowThermalCurveCanvas: View {
    let temperatures: [Double]
    let labels: [String]

    var body: some View {
        Canvas { ctx, size in
            guard !temperatures.isEmpty else { return }
            let padX: CGFloat = 14
            let padTop: CGFloat = 12
            let padBot: CGFloat = 16
            let plotW = max(1, size.width - padX * 2)
            let plotH = max(1, size.height - padTop - padBot)

            let minVal = max(50.0, (temperatures.min() ?? 85.0) - 2.5)
            let maxVal = min(100.0, (temperatures.max() ?? 96.0) + 2.5)
            let span = max(4.0, maxVal - minVal)

            for i in 0...3 {
                let y = padTop + plotH * CGFloat(i) / 3.0
                var grid = Path()
                grid.move(to: CGPoint(x: padX, y: y))
                grid.addLine(to: CGPoint(x: size.width - padX, y: y))
                ctx.stroke(grid, with: .color(Color.black.opacity(0.06)), lineWidth: 0.7)
            }

            let points: [CGPoint] = temperatures.enumerated().map { idx, temp in
                let x = temperatures.count == 1
                    ? size.width / 2
                    : padX + plotW * CGFloat(idx) / CGFloat(temperatures.count - 1)
                let y = padTop + plotH * CGFloat(1.0 - (temp - minVal) / span)
                return CGPoint(x: x, y: y)
            }

            var curve = Path()
            curve.move(to: points[0])
            for i in 1..<points.count {
                let p0 = points[i - 1]
                let p1 = points[i]
                let midX = (p0.x + p1.x) / 2
                curve.addCurve(
                    to: p1,
                    control1: CGPoint(x: midX, y: p0.y),
                    control2: CGPoint(x: midX, y: p1.y)
                )
            }

            var area = curve
            area.addLine(to: CGPoint(x: points.last!.x, y: padTop + plotH))
            area.addLine(to: CGPoint(x: points.first!.x, y: padTop + plotH))
            area.closeSubpath()

            ctx.drawLayer { layer in
                layer.clip(to: area)
                layer.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(
                        Gradient(colors: FellowTheme.linearRainbowColors.map { $0.opacity(0.32) }),
                        startPoint: CGPoint(x: padX, y: 0),
                        endPoint: CGPoint(x: size.width - padX, y: 0)
                    )
                )
                layer.blendMode = .destinationIn
                layer.fill(
                    Path(CGRect(x: 0, y: padTop, width: size.width, height: plotH)),
                    with: .linearGradient(
                        Gradient(colors: [.white, .white.opacity(0.02)]),
                        startPoint: CGPoint(x: 0, y: padTop),
                        endPoint: CGPoint(x: 0, y: padTop + plotH)
                    )
                )
            }

            let rainbowStroke = GraphicsContext.Shading.linearGradient(
                Gradient(colors: FellowTheme.linearRainbowColors),
                startPoint: CGPoint(x: padX, y: 0),
                endPoint: CGPoint(x: size.width - padX, y: 0)
            )
            ctx.drawLayer { glow in
                glow.addFilter(.blur(radius: 3.5))
                glow.stroke(curve, with: rainbowStroke, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            }
            ctx.stroke(curve, with: rainbowStroke, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

            for (idx, pt) in points.enumerated() {
                let frac = points.count == 1 ? 0.5 : Double(idx) / Double(points.count - 1)
                let col = sampleRainbow(at: frac)
                let outer = CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9, height: 9)
                let inner = CGRect(x: pt.x - 2.6, y: pt.y - 2.6, width: 5.2, height: 5.2)
                ctx.fill(Path(ellipseIn: outer), with: .color(.white))
                ctx.fill(Path(ellipseIn: inner), with: .color(col))

                if idx < labels.count {
                    ctx.draw(
                        Text(labels[idx])
                            .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(FellowTheme.inkMuted),
                        at: CGPoint(x: pt.x, y: size.height - 6)
                    )
                }
            }
        }
    }

    private func sampleRainbow(at t: Double) -> Color {
        let cols = FellowTheme.linearRainbowColors
        let idx = min(cols.count - 1, max(0, Int((t * Double(cols.count - 1)).rounded())))
        return cols[idx]
    }
}
