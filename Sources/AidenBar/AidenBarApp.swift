import AidenCore
import AppKit
import Combine
import SwiftUI

@main
struct AidenBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

/// Borderless floating panel allowing true translucent Liquid Glass backdrop refraction and keyboard focus.
final class FloatingGlassPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appState = AppState()
    private var statusItem: NSStatusItem?
    private var panel: FloatingGlassPanel?
    private var hostingController: NSHostingController<PopoverRootView>?
    private var cancellables = Set<AnyCancellable>()
    private var globalMonitor: Any?
    private var localMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--render-showcase"), idx + 1 < args.count {
            ShowcaseRenderer.run(outputDirectory: args[idx + 1])
            NSApp.terminate(nil)
            return
        }
        if let idx = args.firstIndex(of: "--render-twitter"), idx + 1 < args.count {
            ShowcaseRenderer.runTwitterPack(outputDirectory: args[idx + 1])
            NSApp.terminate(nil)
            return
        }

        NSApp.setActivationPolicy(.accessory)

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "cup.and.saucer.fill", accessibilityDescription: "AidenBar")
            button.target = self
            button.action = #selector(handleStatusClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item

        let hosting = NSHostingController(rootView: PopoverRootView(app: appState))
        hosting.sizingOptions = .preferredContentSize
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor
        hostingController = hosting

        let win = FloatingGlassPanel(
            contentRect: NSRect(x: 0, y: 0, width: 356, height: 420),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = true
        win.level = .statusBar
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        win.appearance = NSAppearance(named: .aqua)
        win.contentViewController = hosting
        panel = win

        // Update menu bar icon when brewing state changes
        appState.$device
            .receive(on: RunLoop.main)
            .sink { [weak self] dev in
                guard let self, let button = self.statusItem?.button else { return }
                let name = (dev?.isActivelyBrewing == true) ? "cup.and.heat.waves.fill" : "cup.and.saucer.fill"
                button.image = NSImage(systemSymbolName: name, accessibilityDescription: "AidenBar")
            }
            .store(in: &cancellables)

        // Reposition panel smoothly when tab / auth / editor expands or collapses height
        Publishers.Merge4(
            appState.$selectedTab.map { _ in () },
            appState.$isAuthenticated.map { _ in () },
            appState.$expandedProfileId.map { _ in () },
            appState.$bannerMessage.map { _ in () }
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(30))
                self?.repositionPanelIfVisible()
            }
        }
        .store(in: &cancellables)
    }

    @objc private func handleStatusClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePanel(sender)
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showContextMenu()
        } else {
            togglePanel(sender)
        }
    }

    private func togglePanel(_ sender: NSStatusBarButton) {
        guard let panel else { return }
        if panel.isVisible {
            closePanel()
        } else {
            positionPanel(relativeTo: sender)
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
            appState.isPopoverVisible = true
            if appState.isAuthenticated && appState.selectedTab != .live {
                Task { await appState.refreshAll() }
            }
            installDismissMonitors()
        }
    }

    private func closePanel() {
        panel?.orderOut(nil)
        appState.isPopoverVisible = false
        removeDismissMonitors()
    }

    private func repositionPanelIfVisible() {
        guard let panel, panel.isVisible, let button = statusItem?.button else { return }
        positionPanel(relativeTo: button)
    }

    private func positionPanel(relativeTo button: NSStatusBarButton) {
        guard let panel, let hosting = hostingController, let btnWin = button.window else { return }
        hosting.view.layoutSubtreeIfNeeded()
        let fitting = hosting.view.fittingSize
        let width: CGFloat = 356
        let height = max(200, fitting.height)

        let btnRectInScreen = btnWin.convertToScreen(button.convert(button.bounds, to: nil))
        let screenFrame = btnWin.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var x = btnRectInScreen.midX - width / 2
        x = max(screenFrame.minX + 8, min(x, screenFrame.maxX - width - 8))
        let y = btnRectInScreen.minY - height - 6

        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
    }

    private func showContextMenu() {
        closePanel()
        guard let item = statusItem else { return }

        let menu = NSMenu()
        let statusTitle: String
        if !appState.isAuthenticated {
            statusTitle = "Non connecté"
        } else if let dev = appState.device {
            let name = dev.displayName ?? "Aiden"
            statusTitle = "\(name) · \(dev.brewPhase.displayName)"
        } else {
            statusTitle = "Aiden"
        }

        let header = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        if appState.isAuthenticated {
            let refreshItem = NSMenuItem(title: "Actualiser", action: #selector(menuRefresh), keyEquivalent: "r")
            refreshItem.target = self
            menu.addItem(refreshItem)

            let signOutItem = NSMenuItem(title: "Déconnexion", action: #selector(menuSignOut), keyEquivalent: "")
            signOutItem.target = self
            menu.addItem(signOutItem)
            menu.addItem(.separator())
        }

        let quitItem = NSMenuItem(title: "Quitter", action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    @objc private func menuRefresh() {
        Task { await appState.refreshAll() }
    }

    @objc private func menuSignOut() {
        appState.signOut()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    private func installDismissMonitors() {
        removeDismissMonitors()
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.closePanel()
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            if event.keyCode == 53 { // Esc
                Task { @MainActor in self?.closePanel() }
                return nil
            }
            return event
        }
    }

    private func removeDismissMonitors() {
        if let m = globalMonitor {
            NSEvent.removeMonitor(m)
            globalMonitor = nil
        }
        if let m = localMonitor {
            NSEvent.removeMonitor(m)
            localMonitor = nil
        }
    }
}

struct PopoverRootView: View {
    @ObservedObject var app: AppState

    var body: some View {
        VStack(spacing: 12) {
            if app.isAuthenticated {
                topTabBar

                if let msg = app.bannerMessage {
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: app.bannerIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .font(.system(size: 11.5))
                            .foregroundStyle(app.bannerIsError ? FellowTheme.heaterCoral : FellowTheme.basketGreen)
                            .padding(.top, 1)
                        Text(msg)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(FellowTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            app.bannerMessage = nil
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(FellowTheme.inkMuted)
                        }
                        .buttonStyle(.plain)
                        .help("Fermer")
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .liquidGlassCard(cornerRadius: 14, tintWhite: 0.20)
                    .help(msg)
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
            }
        }
        .padding(14)
        .frame(width: 356)
        .liquidGlassPanel(cornerRadius: 24)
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
                                    .fill(Color.white.opacity(0.68))
                                    .shadow(color: Color.black.opacity(0.07), radius: 4, y: 1)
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
        HStack(spacing: 10) {
            HStack(spacing: 5) {
                Circle()
                    .fill((app.device?.isConnected == true) ? FellowTheme.basketGreen : FellowTheme.inkMuted)
                    .frame(width: 6, height: 6)
                Text(app.device?.displayName ?? "Aiden")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(FellowTheme.inkSecondary)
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
            .help("Actualiser")
        }
        .padding(.top, 2)
    }
}
