import AidenCore
import SwiftUI

@main
struct AidenBarApp: App {
    @StateObject private var app = AppState()

    var body: some Scene {
        MenuBarExtra("AidenBar", systemImage: app.menuBarIconName) {
            PopoverRootView(app: app)
        }
        .menuBarExtraStyle(.window)
    }
}

struct PopoverRootView: View {
    @ObservedObject var app: AppState

    var body: some View {
        ZStack {
            // Subtle warm-cool luminous wash behind glass cards for crisp Liquid Glass depth
            LinearGradient(
                colors: [
                    Color(red: 0.96, green: 0.97, blue: 0.99).opacity(0.65),
                    Color(red: 0.98, green: 0.95, blue: 0.96).opacity(0.45),
                    Color(red: 0.94, green: 0.97, blue: 0.99).opacity(0.60),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                if app.isAuthenticated {
                    topTabBar

                    if let msg = app.bannerMessage {
                        HStack(spacing: 6) {
                            Image(systemName: app.bannerIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(app.bannerIsError ? FellowTheme.heaterCoral : FellowTheme.basketGreen)
                            Text(msg)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(FellowTheme.ink)
                                .lineLimit(2)
                            Spacer()
                            Button {
                                app.bannerMessage = nil
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(FellowTheme.inkMuted)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .liquidGlassPill(selectedRainbow: false)
                    }

                    switch app.selectedTab {
                    case .brew:
                        BrewTabView(app: app)
                    case .profiles:
                        ProfilesTabView(app: app)
                    case .live:
                        LiveMonitorTabView(app: app)
                    }

                    footerBar
                } else {
                    LoginView(app: app)
                    HStack {
                        Spacer()
                        Button("Quitter") {
                            NSApplication.shared.terminate(nil)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(FellowTheme.inkMuted)
                    }
                }
            }
            .padding(14)
        }
        .frame(width: 356)
        .onAppear {
            app.isPopoverVisible = true
            if app.isAuthenticated && app.selectedTab != .live {
                Task { await app.refreshAll() }
            }
        }
        .onDisappear {
            app.isPopoverVisible = false
        }
    }

    private var topTabBar: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                let active = app.selectedTab == tab
                Button {
                    app.selectedTab = tab
                } label: {
                    HStack(spacing: 5) {
                        if tab == .live && app.isLivePolling {
                            Circle()
                                .fill(FellowTheme.basketGreen)
                                .frame(width: 6, height: 6)
                        }
                        Text(tab.rawValue)
                            .font(.system(size: 12, weight: active ? .bold : .medium, design: .rounded))
                            .foregroundStyle(active ? FellowTheme.ink : FellowTheme.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        Group {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(Color.white.opacity(0.88))
                                    .shadow(color: Color.black.opacity(0.08), radius: 4, y: 1)
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3.5)
        .liquidGlassPill(selectedRainbow: false)
    }

    private var footerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 5) {
                Circle()
                    .fill((app.device?.isConnected == true) ? FellowTheme.basketGreen : FellowTheme.inkMuted)
                    .frame(width: 6, height: 6)
                Text(app.device?.displayName ?? "Aiden")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(FellowTheme.inkSecondary)
                if let fw = app.device?.firmwareVersion {
                    Text("v\(fw)")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(FellowTheme.inkMuted)
                }
            }

            Spacer()

            Button {
                Task { await app.refreshAll() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(FellowTheme.inkSecondary)
            }
            .buttonStyle(.plain)
            .help("Rafraîchir")

            Button("Déconnexion") {
                app.signOut()
            }
            .buttonStyle(.plain)
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
            .foregroundStyle(FellowTheme.inkMuted)

            Button("Quitter") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
            .foregroundStyle(FellowTheme.inkMuted)
        }
        .padding(.top, 2)
    }
}
