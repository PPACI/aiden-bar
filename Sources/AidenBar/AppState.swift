import AidenCore
import Combine
import Foundation
import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case brew = "Infuser"
    case profiles = "Profils"
    case live = "Live"

    var id: String { rawValue }
}

@MainActor
final class AppState: ObservableObject {
    let client: FellowAPIClient

    // Navigation & popover visibility
    @Published var selectedTab: MainTab = .brew {
        didSet { updateLivePollingState() }
    }
    @Published var isPopoverVisible = false {
        didSet { updateLivePollingState() }
    }

    // Auth
    @Published var isAuthenticated = false
    @Published var loginEmail = ""
    @Published var loginPassword = ""
    @Published var isLoggingIn = false
    @Published var authError: String?

    // Device & Profiles
    @Published var device: DeviceState?
    @Published var profiles: [CoffeeProfile] = []
    @Published var selectedProfileId: String = "p0"
    @Published var selectedWaterMl: Int = 350
    @Published var isRefreshing = false
    @Published var isStartingBrew = false
    @Published var bannerMessage: String?
    @Published var bannerIsError = false

    // Profile Editor
    @Published var expandedProfileId: String?
    @Published var editingProfile: CoffeeProfile?
    @Published var isCreatingNewProfile = false
    @Published var isSavingProfile = false
    @Published var editorError: String?

    // Live 2s in-memory monitoring (active ONLY when selectedTab == .live && isPopoverVisible)
    @Published var liveSamples: [TelemetrySample] = []
    @Published var isLivePolling = false
    @Published var liveError: String?
    @Published var hoveredSampleIndex: Int?
    private var liveTask: Task<Void, Never>?
    private let maxLiveSamples = 120

    init(client: FellowAPIClient = FellowAPIClient()) {
        self.client = client
        Task { [weak self] in
            await self?.bootstrap()
        }
    }

    // MARK: - Computed helpers

    var selectedProfile: CoffeeProfile? {
        profiles.first { $0.id == selectedProfileId }
            ?? profiles.first { $0.folder == "Custom" }
            ?? profiles.first
    }

    var safetyReasons: [String] {
        guard let device else { return ["Chargement de l'état..."] }
        return StartSafetyChecker.blockingReasons(for: device)
    }

    var canStartBrew: Bool {
        safetyReasons.isEmpty && !isStartingBrew
    }

    var menuBarIconName: String {
        if device?.isActivelyBrewing == true {
            return "cup.and.heat.waves.fill"
        }
        return "cup.and.saucer.fill"
    }

    var liveElapsedSeconds: Int {
        guard let first = liveSamples.first?.timestamp,
              let last = liveSamples.last?.timestamp else { return 0 }
        return max(0, Int(last.timeIntervalSince(first)))
    }

    // MARK: - Lifecycle & Auth

    func bootstrap() async {
        if let existing = await client.currentSession(), existing.deviceId != nil {
            isAuthenticated = true
            await refreshAll()
        } else {
            isAuthenticated = false
        }
    }

    func signIn() async {
        let email = loginEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let password = loginPassword
        guard !email.isEmpty, !password.isEmpty else {
            authError = "Saisis ton email et ton mot de passe Fellow."
            return
        }
        isLoggingIn = true
        authError = nil
        defer {
            loginPassword = "" // Never keep password in memory longer than login call
            isLoggingIn = false
        }
        do {
            let dev = try await client.login(email: email, password: password)
            device = dev
            isAuthenticated = true
            if let ml = dev.ibWaterQuantity { selectedWaterMl = ml }
            if let pid = dev.ibSelectedProfileId { selectedProfileId = pid }
            await refreshAll()
        } catch {
            authError = error.localizedDescription
        }
    }

    func signOut() {
        stopLivePolling()
        liveSamples.removeAll()
        try? awaitSignOutSync()
    }

    private func awaitSignOutSync() throws {
        Task { [weak self] in
            guard let self else { return }
            try? await self.client.signOut()
            self.isAuthenticated = false
            self.device = nil
            self.profiles = []
            self.expandedProfileId = nil
            self.editingProfile = nil
        }
    }

    // MARK: - Data refresh

    func refreshAll() async {
        guard isAuthenticated else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            async let devReq = client.fetchDevice()
            async let profReq = client.fetchProfiles()
            let (dev, profs) = try await (devReq, profReq)
            self.device = dev
            self.profiles = sortProfiles(profs)
            if !self.profiles.contains(where: { $0.id == self.selectedProfileId }) {
                self.selectedProfileId = dev.ibSelectedProfileId
                    ?? self.profiles.first?.id
                    ?? "p0"
            }
            if let ml = dev.ibWaterQuantity, (150...1500).contains(ml), self.selectedWaterMl == 350 {
                // Keep user's explicit selection if already tweaked; initialize on first load
                if liveSamples.isEmpty {
                    self.selectedWaterMl = ml
                }
            }
        } catch FellowAPIError.notAuthenticated {
            isAuthenticated = false
        } catch {
            showBanner(error.localizedDescription, isError: true)
        }
    }

    private func sortProfiles(_ list: [CoffeeProfile]) -> [CoffeeProfile] {
        let rank: (CoffeeProfile) -> Int = { p in
            if p.folder == "Custom" { return 0 }
            if p.folder == "Fellow" { return 1 }
            return 2
        }
        return list.sorted { a, b in
            let ra = rank(a), rb = rank(b)
            if ra != rb { return ra < rb }
            return a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
        }
    }

    // MARK: - Remote Brew

    func startBrew() async {
        guard let profile = selectedProfile, let pid = profile.id else {
            showBanner("Aucun profil sélectionné.", isError: true)
            return
        }
        isStartingBrew = true
        bannerMessage = nil
        defer { isStartingBrew = false }
        do {
            let res = try await client.startBrew(profileId: pid, waterMl: selectedWaterMl)
            showBanner("Infusion lancée : \(res.title ?? profile.title) · \(res.amountOfWater ?? selectedWaterMl) ml", isError: false)
            selectedTab = .live
        } catch {
            showBanner(error.localizedDescription, isError: true)
        }
    }

    // MARK: - Profile Editor

    func toggleExpand(_ profile: CoffeeProfile) {
        editorError = nil
        isCreatingNewProfile = false
        if expandedProfileId == profile.id {
            expandedProfileId = nil
            editingProfile = nil
        } else {
            expandedProfileId = profile.id
            editingProfile = profile
        }
    }

    func beginCreateProfile(basedOn template: CoffeeProfile? = nil) {
        editorError = nil
        isCreatingNewProfile = true
        expandedProfileId = "__new__"
        if let t = template {
            var copy = t
            copy.title = sanitizeTitle("\(t.title) Custom")
            editingProfile = CoffeeProfile(
                id: nil,
                profileType: copy.profileType,
                title: copy.title,
                ratio: copy.ratio,
                bloomEnabled: copy.bloomEnabled,
                bloomRatio: copy.bloomRatio,
                bloomDuration: copy.bloomDuration,
                bloomTemperature: copy.bloomTemperature,
                overallTemperature: copy.overallTemperature ?? 92.0,
                ssPulsesEnabled: copy.ssPulsesEnabled,
                ssPulsesNumber: copy.ssPulsesNumber,
                ssPulsesInterval: copy.ssPulsesInterval,
                ssPulseTemperatures: copy.ssPulseTemperatures,
                batchPulsesEnabled: copy.batchPulsesEnabled,
                batchPulsesNumber: copy.batchPulsesNumber,
                batchPulsesInterval: copy.batchPulsesInterval,
                batchPulseTemperatures: copy.batchPulseTemperatures
            )
        } else {
            editingProfile = CoffeeProfile(title: "V60 Custom", ratio: 18.0)
        }
    }

    func cancelEdit() {
        isCreatingNewProfile = false
        expandedProfileId = nil
        editingProfile = nil
        editorError = nil
    }

    func saveEditingProfile() async {
        guard let draft = editingProfile else { return }
        editorError = nil
        do {
            try ProfileValidator.validate(draft)
        } catch {
            editorError = error.localizedDescription
            return
        }

        isSavingProfile = true
        defer { isSavingProfile = false }
        do {
            if isCreatingNewProfile || draft.id == nil {
                let created = try await client.createProfile(draft)
                if let newId = created.id {
                    selectedProfileId = newId
                }
                showBanner("Profil créé : \(created.title)", isError: false)
            } else if let pid = draft.id {
                try await client.updateProfile(id: pid, profile: draft)
                showBanner("Profil mis à jour : \(draft.title)", isError: false)
            }
            isCreatingNewProfile = false
            expandedProfileId = nil
            editingProfile = nil
            await refreshAll()
        } catch {
            editorError = error.localizedDescription
        }
    }

    func deleteProfile(_ profile: CoffeeProfile) async {
        guard let pid = profile.id, profile.isEditable else { return }
        isSavingProfile = true
        defer { isSavingProfile = false }
        do {
            try await client.deleteProfile(id: pid)
            if expandedProfileId == pid {
                expandedProfileId = nil
                editingProfile = nil
            }
            showBanner("Profil supprimé : \(profile.title)", isError: false)
            await refreshAll()
        } catch {
            editorError = error.localizedDescription
        }
    }

    private func sanitizeTitle(_ raw: String) -> String {
        let allowed = CharacterSet(
            charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 !@#$%&*-+?/.,:)("
        )
        let filtered = String(raw.unicodeScalars.filter { allowed.contains($0) })
        return String(filtered.prefix(50)).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Live 2-Second Monitor (strictly while Live tab is visible)

    private func updateLivePollingState() {
        if isAuthenticated && isPopoverVisible && selectedTab == .live {
            startLivePolling()
        } else {
            stopLivePolling()
        }
    }

    private func startLivePolling() {
        guard liveTask == nil else { return }
        isLivePolling = true
        liveError = nil
        liveTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.pollLiveOnce()
                try? await Task.sleep(for: .seconds(2.0))
            }
        }
    }

    func stopLivePolling() {
        liveTask?.cancel()
        liveTask = nil
        isLivePolling = false
    }

    func clearLiveBuffer() {
        liveSamples.removeAll()
        hoveredSampleIndex = nil
    }

    private func pollLiveOnce() async {
        do {
            let dev = try await client.fetchDevice()
            self.device = dev
            self.liveError = nil
            let activeProfId = dev.brewingProfileId ?? dev.ibSelectedProfileId ?? selectedProfileId
            let activeProf = profiles.first { $0.id == activeProfId } ?? selectedProfile
            let sample = TelemetrySample(device: dev, activeProfile: activeProf)
            liveSamples.append(sample)
            if liveSamples.count > maxLiveSamples {
                liveSamples.removeFirst(liveSamples.count - maxLiveSamples)
            }
        } catch FellowAPIError.notAuthenticated {
            stopLivePolling()
            isAuthenticated = false
        } catch {
            liveError = error.localizedDescription
        }
    }

    private func showBanner(_ text: String, isError: Bool) {
        bannerMessage = text
        bannerIsError = isError
    }
}
