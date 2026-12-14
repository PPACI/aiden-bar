import Foundation
import Observation

/// Polls live device telemetry every 2 seconds ONLY while the monitoring view is open.
/// Keeps an in-memory rolling window (no disk history, zero background traffic when closed).
@MainActor
@Observable
public final class LiveMonitor {
    public private(set) var samples: [TelemetrySample] = []
    public private(set) var latestDevice: DeviceState?
    public private(set) var isRunning = false
    public private(set) var lastError: String?

    private let client: FellowAPIClient
    private let maxSamples: Int
    private let intervalSeconds: Double
    private var pollTask: Task<Void, Never>?

    public init(client: FellowAPIClient, maxSamples: Int = 120, intervalSeconds: Double = 2.0) {
        self.client = client
        self.maxSamples = maxSamples
        self.intervalSeconds = intervalSeconds
    }

    public func start(activeProfileProvider: @escaping @MainActor () -> CoffeeProfile? = { nil }) {
        guard pollTask == nil else { return }
        isRunning = true
        lastError = nil
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.pollOnce(activeProfile: activeProfileProvider())
                try? await Task.sleep(for: .seconds(self.intervalSeconds))
            }
        }
    }

    public func stop() {
        pollTask?.cancel()
        pollTask = nil
        isRunning = false
    }

    public func clear() {
        samples.removeAll()
    }

    private func pollOnce(activeProfile: CoffeeProfile?) async {
        do {
            let device = try await client.fetchDevice()
            latestDevice = device
            lastError = nil
            let sample = TelemetrySample(device: device, activeProfile: activeProfile)
            samples.append(sample)
            if samples.count > maxSamples {
                samples.removeFirst(samples.count - maxSamples)
            }
        } catch {
            lastError = error.localizedDescription
        }
    }
}
