import Foundation

public enum BrewPhase: String, Codable, Sendable, Equatable {
    case idle
    case bloom
    case pulse1 = "pulse_1"
    case pulse2 = "pulse_2"
    case pulse3 = "pulse_3"
    case pulse4 = "pulse_4"
    case pulse5 = "pulse_5"
    case pulse6 = "pulse_6"
    case pulse7 = "pulse_7"
    case pulse8 = "pulse_8"
    case pulse9 = "pulse_9"
    case pulse10 = "pulse_10"
    case dripFinish = "drip_finish"
    case paused
    case brewing
    case unknown

    public var displayName: String {
        switch self {
        case .idle: return "Veille"
        case .bloom: return "Bloom"
        case .pulse1: return "Pulse 1"
        case .pulse2: return "Pulse 2"
        case .pulse3: return "Pulse 3"
        case .pulse4: return "Pulse 4"
        case .pulse5: return "Pulse 5"
        case .pulse6: return "Pulse 6"
        case .pulse7: return "Pulse 7"
        case .pulse8: return "Pulse 8"
        case .pulse9: return "Pulse 9"
        case .pulse10: return "Pulse 10"
        case .dripFinish: return "Égouttage"
        case .paused: return "Pause"
        case .brewing: return "Infusion"
        case .unknown: return "—"
        }
    }

    public var isActive: Bool {
        self != .idle && self != .unknown
    }

    public static func from(stateValue: String?, fallbackBrewing: Bool?) -> BrewPhase {
        guard let val = stateValue else {
            return fallbackBrewing == true ? .brewing : .idle
        }
        switch val {
        case "b": return .bloom
        case "d": return .dripFinish
        case "pa": return .paused
        default:
            if val.hasPrefix("p"), let n = Int(val.dropFirst()), (1...10).contains(n) {
                return BrewPhase(rawValue: "pulse_\(n)") ?? .unknown
            }
            return .unknown
        }
    }
}

public struct LiveState: Codable, Sendable, Equatable {
    public let value: String?
    public let error: String?
    public let lidClosed: Bool?
    public let missingWater: Bool?
    public let carafePresent: Bool?
    public let showerHeadPresent: Bool?
    public let singleBrewBasketPresent: Bool?
    public let batchBrewBasketPresent: Bool?

    enum CodingKeys: String, CodingKey {
        case value
        case error
        case lidClosed = "lid_closed"
        case missingWater = "missing_water"
        case carafePresent = "carafe_present"
        case showerHeadPresent = "shower_head_present"
        case singleBrewBasketPresent = "single_brew_basket_present"
        case batchBrewBasketPresent = "batch_brew_basket_present"
    }
}

public struct DeviceState: Codable, Sendable, Equatable {
    public let id: String
    public let displayName: String?
    public let sku: String?
    public let firmwareVersion: String?
    public let isConnected: Bool?
    public let brewing: Bool?
    public let doBrew: Bool?
    public let heaterOn: Bool?
    public let pumpOn: Bool?
    public let cleaning: Bool?
    public let rinsing: Bool?
    public let lidClosed: Bool?
    public let carafePresent: Bool?
    public let singleBrewBasketPresent: Bool?
    public let batchBrewBasketPresent: Bool?
    public let showerHeadPresent: Bool?
    public let missingWater: Bool?
    public let ibSelectedProfileId: String?
    public let ibWaterQuantity: Int?
    public let brewingProfileId: String?
    public let brewingWaterVolumeMl: Int?
    public let brewingWaterTemperatureC: Double?
    public let totalBrewingCycles: Int?
    public let totalWaterVolumeL: Double?
    public let chimeVolume: Int?
    public let version: Int?
    public let unsynced: [String]?
    public let enabledFlags: [String]?
    public let state: LiveState?
    public let profiles: [CoffeeProfile]?
    public let schedules: [BrewSchedule]?

    public var brewPhase: BrewPhase {
        BrewPhase.from(stateValue: state?.value, fallbackBrewing: brewing)
    }

    public var isActivelyBrewing: Bool {
        state != nil || brewing == true
    }

    /// API field is named `totalWaterVolumeL` but returns milliliters on live devices.
    public var totalWaterLiters: Double? {
        guard let raw = totalWaterVolumeL else { return nil }
        return raw > 100 ? raw / 1000.0 : raw
    }

    public var authoritativeLidClosed: Bool {
        state?.lidClosed ?? lidClosed ?? false
    }

    public var authoritativeMissingWater: Bool {
        (state?.missingWater == true) || (missingWater == true)
    }

    public var authoritativeShowerHeadPresent: Bool {
        state?.showerHeadPresent ?? showerHeadPresent ?? false
    }

    public var basketKind: BasketKind {
        if (state?.singleBrewBasketPresent ?? singleBrewBasketPresent) == true {
            return .singleServe
        }
        if (state?.batchBrewBasketPresent ?? batchBrewBasketPresent) == true {
            return .batch
        }
        return .none
    }
}

public enum BasketKind: String, Sendable, Equatable {
    case singleServe
    case batch
    case none

    public var label: String {
        switch self {
        case .singleServe: return "Single Serve (Green)"
        case .batch: return "Batch Brew (Blue)"
        case .none: return "No Basket"
        }
    }
}

public struct CoffeeProfile: Codable, Sendable, Equatable, Identifiable {
    public let id: String?
    public var profileType: Int
    public var title: String
    public var ratio: Double
    public var bloomEnabled: Bool
    public var bloomRatio: Double
    public var bloomDuration: Int
    public var bloomTemperature: Double
    public var overallTemperature: Double?
    public var ssPulsesEnabled: Bool
    public var ssPulsesNumber: Int
    public var ssPulsesInterval: Int
    public var ssPulseTemperatures: [Double]
    public var batchPulsesEnabled: Bool
    public var batchPulsesNumber: Int
    public var batchPulsesInterval: Int
    public var batchPulseTemperatures: [Double]
    public let folder: String?
    public let isDefaultProfile: Bool?

    public init(
        id: String? = nil,
        profileType: Int = 0,
        title: String,
        ratio: Double,
        bloomEnabled: Bool = true,
        bloomRatio: Double = 2.5,
        bloomDuration: Int = 40,
        bloomTemperature: Double = 94.0,
        overallTemperature: Double? = 91.0,
        ssPulsesEnabled: Bool = true,
        ssPulsesNumber: Int = 3,
        ssPulsesInterval: Int = 25,
        ssPulseTemperatures: [Double] = [93.0, 91.0, 88.0],
        batchPulsesEnabled: Bool = true,
        batchPulsesNumber: Int = 3,
        batchPulsesInterval: Int = 30,
        batchPulseTemperatures: [Double] = [92.5, 90.5, 88.0],
        folder: String? = nil,
        isDefaultProfile: Bool? = nil
    ) {
        self.id = id
        self.profileType = profileType
        self.title = title
        self.ratio = ratio
        self.bloomEnabled = bloomEnabled
        self.bloomRatio = bloomRatio
        self.bloomDuration = bloomDuration
        self.bloomTemperature = bloomTemperature
        self.overallTemperature = overallTemperature
        self.ssPulsesEnabled = ssPulsesEnabled
        self.ssPulsesNumber = ssPulsesNumber
        self.ssPulsesInterval = ssPulsesInterval
        self.ssPulseTemperatures = ssPulseTemperatures
        self.batchPulsesEnabled = batchPulsesEnabled
        self.batchPulsesNumber = batchPulsesNumber
        self.batchPulsesInterval = batchPulsesInterval
        self.batchPulseTemperatures = batchPulseTemperatures
        self.folder = folder
        self.isDefaultProfile = isDefaultProfile
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(String.self, forKey: .id)
        self.profileType = try c.decodeIfPresent(Int.self, forKey: .profileType) ?? 0
        self.title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Untitled"
        self.ratio = try c.decodeIfPresent(Double.self, forKey: .ratio) ?? 16.0
        self.bloomEnabled = try c.decodeIfPresent(Bool.self, forKey: .bloomEnabled) ?? true
        self.bloomRatio = try c.decodeIfPresent(Double.self, forKey: .bloomRatio) ?? 2.0
        self.bloomDuration = try c.decodeIfPresent(Int.self, forKey: .bloomDuration) ?? 30
        self.bloomTemperature = try c.decodeIfPresent(Double.self, forKey: .bloomTemperature) ?? 93.0
        self.overallTemperature = try c.decodeIfPresent(Double.self, forKey: .overallTemperature)
        self.ssPulsesEnabled = try c.decodeIfPresent(Bool.self, forKey: .ssPulsesEnabled) ?? false
        self.ssPulsesNumber = try c.decodeIfPresent(Int.self, forKey: .ssPulsesNumber) ?? 1
        self.ssPulsesInterval = try c.decodeIfPresent(Int.self, forKey: .ssPulsesInterval) ?? 25
        self.ssPulseTemperatures = try c.decodeIfPresent([Double].self, forKey: .ssPulseTemperatures) ?? []
        self.batchPulsesEnabled = try c.decodeIfPresent(Bool.self, forKey: .batchPulsesEnabled) ?? false
        self.batchPulsesNumber = try c.decodeIfPresent(Int.self, forKey: .batchPulsesNumber) ?? 1
        self.batchPulsesInterval = try c.decodeIfPresent(Int.self, forKey: .batchPulsesInterval) ?? 30
        self.batchPulseTemperatures = try c.decodeIfPresent([Double].self, forKey: .batchPulseTemperatures) ?? []
        self.folder = try c.decodeIfPresent(String.self, forKey: .folder)
        self.isDefaultProfile = try c.decodeIfPresent(Bool.self, forKey: .isDefaultProfile)
    }

    public var isEditable: Bool {
        isDefaultProfile != true && folder != "Fellow" && folder != "drops"
    }

    /// Writable payload omitting server-owned fields.
    public func toWritePayload() -> ProfileWritePayload {
        ProfileWritePayload(
            profileType: profileType,
            title: title,
            ratio: ratio,
            bloomEnabled: bloomEnabled,
            bloomRatio: bloomRatio,
            bloomDuration: bloomDuration,
            bloomTemperature: bloomTemperature,
            overallTemperature: overallTemperature ?? 92.0,
            ssPulsesEnabled: ssPulsesEnabled,
            ssPulsesNumber: ssPulsesNumber,
            ssPulsesInterval: ssPulsesInterval,
            ssPulseTemperatures: ssPulseTemperatures,
            batchPulsesEnabled: batchPulsesEnabled,
            batchPulsesNumber: batchPulsesNumber,
            batchPulsesInterval: batchPulsesInterval,
            batchPulseTemperatures: batchPulseTemperatures
        )
    }
}

public struct ProfileWritePayload: Codable, Sendable, Equatable {
    public let profileType: Int
    public let title: String
    public let ratio: Double
    public let bloomEnabled: Bool
    public let bloomRatio: Double
    public let bloomDuration: Int
    public let bloomTemperature: Double
    public let overallTemperature: Double
    public let ssPulsesEnabled: Bool
    public let ssPulsesNumber: Int
    public let ssPulsesInterval: Int
    public let ssPulseTemperatures: [Double]
    public let batchPulsesEnabled: Bool
    public let batchPulsesNumber: Int
    public let batchPulsesInterval: Int
    public let batchPulseTemperatures: [Double]
}

public struct BrewSchedule: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let days: [Bool]
    public let secondFromStartOfTheDay: Int
    public let enabled: Bool
    public let amountOfWater: Int
    public let profileId: String
}

public struct StartBrewResponse: Codable, Sendable, Equatable {
    public let id: String?
    public let title: String?
    public let amountOfWater: Int?
    public let ratio: Double?
}

public struct TelemetrySample: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let timestamp: Date
    public let phase: BrewPhase
    public let heaterOn: Bool
    public let pumpOn: Bool
    public let brewing: Bool
    public let doBrew: Bool
    public let shadowVersion: Int?
    public let targetTemperatureC: Double?
    public let lidClosed: Bool
    public let missingWater: Bool
    public let basket: BasketKind
    public let carafePresent: Bool

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        device: DeviceState,
        activeProfile: CoffeeProfile? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        let phase = device.brewPhase
        self.phase = phase
        self.heaterOn = device.heaterOn == true
        self.pumpOn = device.pumpOn == true
        self.brewing = device.isActivelyBrewing
        self.doBrew = device.doBrew == true
        self.shadowVersion = device.version
        self.lidClosed = device.authoritativeLidClosed
        self.missingWater = device.authoritativeMissingWater
        self.basket = device.basketKind
        self.carafePresent = (device.state?.carafePresent ?? device.carafePresent) == true
        self.targetTemperatureC = Self.targetTemp(for: phase, profile: activeProfile, basket: device.basketKind)
    }

    private static func targetTemp(for phase: BrewPhase, profile: CoffeeProfile?, basket: BasketKind) -> Double? {
        guard let profile else { return nil }
        switch phase {
        case .bloom:
            return profile.bloomTemperature
        case .pulse1, .pulse2, .pulse3, .pulse4, .pulse5,
             .pulse6, .pulse7, .pulse8, .pulse9, .pulse10:
            let idx = Int(phase.rawValue.replacingOccurrences(of: "pulse_", with: "")) ?? 1
            let temps = (basket == .batch) ? profile.batchPulseTemperatures : profile.ssPulseTemperatures
            guard idx >= 1, idx <= temps.count else { return profile.overallTemperature }
            return temps[idx - 1]
        default:
            return nil
        }
    }
}

public enum ValidationError: Error, LocalizedError, Equatable {
    case invalidTitle
    case outOfRange(field: String, detail: String)
    case pulseCountMismatch(prefix: String, expected: Int, actual: Int)

    public var errorDescription: String? {
        switch self {
        case .invalidTitle:
            return "Nom invalide (sans accents, 50 car. max)."
        case .outOfRange:
            return "Valeur hors limites."
        case .pulseCountMismatch:
            return "Nombre de températures incohérent."
        }
    }
}

public enum ProfileValidator {
    private static let allowedTitleChars = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 !@#$%&*-+?/.,:)("
    )

    public static func validate(_ profile: CoffeeProfile) throws {
        if profile.title.isEmpty || profile.title.count > 50 ||
            profile.title.unicodeScalars.contains(where: { !allowedTitleChars.contains($0) }) {
            throw ValidationError.invalidTitle
        }
        try checkHalfStep("ratio", profile.ratio, min: 14.0, max: 20.0)
        try checkHalfStep("bloomRatio", profile.bloomRatio, min: 1.0, max: 3.0)
        if !(1...120).contains(profile.bloomDuration) {
            throw ValidationError.outOfRange(field: "bloomDuration", detail: "must be 1–120 seconds")
        }
        try checkHalfStep("bloomTemperature", profile.bloomTemperature, min: 50.0, max: 99.0)
        if let overall = profile.overallTemperature {
            try checkHalfStep("overallTemperature", overall, min: 50.0, max: 99.0)
        }
        try checkPulses(
            prefix: "ss",
            count: profile.ssPulsesNumber,
            interval: profile.ssPulsesInterval,
            temps: profile.ssPulseTemperatures
        )
        try checkPulses(
            prefix: "batch",
            count: profile.batchPulsesNumber,
            interval: profile.batchPulsesInterval,
            temps: profile.batchPulseTemperatures
        )
    }

    private static func checkPulses(prefix: String, count: Int, interval: Int, temps: [Double]) throws {
        if !(1...10).contains(count) {
            throw ValidationError.outOfRange(field: "\(prefix)PulsesNumber", detail: "must be 1–10")
        }
        if !(5...60).contains(interval) {
            throw ValidationError.outOfRange(field: "\(prefix)PulsesInterval", detail: "must be 5–60 seconds")
        }
        if temps.count != count {
            throw ValidationError.pulseCountMismatch(prefix: prefix, expected: count, actual: temps.count)
        }
        for (idx, temp) in temps.enumerated() {
            try checkHalfStep("\(prefix)PulseTemperatures[\(idx)]", temp, min: 50.0, max: 99.0)
        }
    }

    private static func checkHalfStep(_ field: String, _ value: Double, min: Double, max: Double) throws {
        let isHalfStep = abs((value * 2.0) - (value * 2.0).rounded()) < 1e-6
        if value < min || value > max || !isHalfStep {
            throw ValidationError.outOfRange(field: field, detail: "must be \(min)–\(max) in 0.5 steps")
        }
    }
}

public enum StartSafetyChecker {
    public static func blockingReasons(for device: DeviceState) -> [String] {
        var reasons: [String] = []
        if !supportsRemoteStart(firmware: device.firmwareVersion) {
            reasons.append("Firmware < 1.5.16")
        }
        if device.isConnected != true {
            reasons.append("Hors ligne")
        }
        if device.isActivelyBrewing {
            reasons.append("Infusion en cours")
        }
        if !device.authoritativeLidClosed {
            reasons.append("Couvercle ouvert")
        }
        if device.authoritativeMissingWater {
            reasons.append("Sans eau")
        }
        if device.cleaning == true || device.rinsing == true {
            reasons.append("Nettoyage en cours")
        }
        switch device.basketKind {
        case .singleServe:
            break
        case .batch:
            if (device.state?.carafePresent ?? device.carafePresent) != true {
                reasons.append("Sans carafe")
            }
        case .none:
            reasons.append("Sans panier")
        }
        return reasons
    }

    public static func supportsRemoteStart(firmware: String?) -> Bool {
        guard let raw = firmware?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return false
        }
        let cleaned = raw.hasPrefix("v") ? String(raw.dropFirst()) : raw
        let base = cleaned.split(separator: "+", maxSplits: 1).first.map(String.init) ?? cleaned
        let parts = base.split(separator: ".").compactMap { Int($0) }
        guard parts.count == 3 else { return false }
        let version = (parts[0], parts[1], parts[2])
        return version >= (1, 5, 16)
    }
}
