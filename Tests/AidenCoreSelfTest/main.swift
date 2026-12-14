import AidenCore
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

final class InMemorySessionStore: SessionStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: FellowSession?

    func load() throws -> FellowSession? {
        lock.lock(); defer { lock.unlock() }
        return stored
    }

    func save(_ session: FellowSession) throws {
        lock.lock(); defer { lock.unlock() }
        stored = session
    }

    func clear() throws {
        lock.lock(); defer { lock.unlock() }
        stored = nil
    }
}

final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (status, data) = try handler(request)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: status,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Realistic Sanitized Fellow API v2 Fixtures

let fullProfilesJSON = """
[
  {
    "id": "p0",
    "profileType": 0,
    "title": "V60",
    "ratio": 18,
    "bloomEnabled": true,
    "bloomRatio": 2.5,
    "bloomDuration": 40,
    "bloomTemperature": 94,
    "overallTemperature": null,
    "ssPulsesEnabled": true,
    "ssPulsesNumber": 3,
    "ssPulsesInterval": 25,
    "ssPulseTemperatures": [93, 91, 88],
    "batchPulsesEnabled": true,
    "batchPulsesNumber": 3,
    "batchPulsesInterval": 30,
    "batchPulseTemperatures": [92.5, 90.5, 88],
    "folder": "Custom",
    "isDefaultProfile": false,
    "instantBrew": false,
    "duration": null,
    "lastGBQuantity": 150,
    "lastUsedTime": 1797240157,
    "synced": true
  },
  {
    "id": "plocal0",
    "profileType": 0,
    "title": "Light Roast",
    "ratio": 17,
    "bloomEnabled": true,
    "bloomRatio": 3,
    "bloomDuration": 45,
    "bloomTemperature": 99,
    "overallTemperature": 99,
    "ssPulsesEnabled": true,
    "ssPulsesNumber": 3,
    "ssPulsesInterval": 23,
    "ssPulseTemperatures": [99, 99, 99],
    "batchPulsesEnabled": true,
    "batchPulsesNumber": 1,
    "batchPulsesInterval": null,
    "batchPulseTemperatures": [99],
    "folder": "Fellow",
    "isDefaultProfile": true,
    "duration": 60
  },
  {
    "id": "plocal3",
    "profileType": 0,
    "title": "Cold Brew",
    "ratio": 14,
    "bloomEnabled": true,
    "bloomRatio": 2.5,
    "bloomDuration": 30,
    "bloomTemperature": 99,
    "overallTemperature": 99,
    "ssPulsesEnabled": false,
    "ssPulsesNumber": null,
    "ssPulsesInterval": null,
    "ssPulseTemperatures": null,
    "batchPulsesEnabled": false,
    "batchPulsesNumber": null,
    "batchPulsesInterval": null,
    "batchPulseTemperatures": null,
    "folder": "Fellow",
    "isDefaultProfile": true
  },
  {
    "id": "d204",
    "profileType": 0,
    "title": "Ethiopia Washed",
    "ratio": 15.5,
    "bloomEnabled": true,
    "bloomRatio": 3,
    "bloomDuration": 35,
    "bloomTemperature": 94,
    "overallTemperature": null,
    "ssPulsesEnabled": true,
    "ssPulsesNumber": 3,
    "ssPulsesInterval": 23,
    "ssPulseTemperatures": [92, 91, 90],
    "batchPulsesEnabled": true,
    "batchPulsesNumber": 2,
    "batchPulsesInterval": 30,
    "batchPulseTemperatures": [93.5, 91.5],
    "folder": "drops",
    "isDefaultProfile": false
  }
]
"""

func makeDeviceJSON(
    firmware: String = "1.5.16",
    connected: Bool = true,
    brewing: Bool = false,
    lidClosed: Bool = true,
    ssBasket: Bool = true,
    batchBasket: Bool = false,
    carafe: Bool = false,
    missingWater: Bool = false,
    stateJSON: String = "null"
) -> String {
    """
    {
      "id": "dev-1",
      "displayName": "Aiden",
      "sku": "EBRWL-EU",
      "firmwareVersion": "\(firmware)",
      "isConnected": \(connected),
      "brewing": \(brewing),
      "doBrew": false,
      "heaterOn": \(brewing),
      "pumpOn": \(brewing),
      "cleaning": false,
      "rinsing": false,
      "lidClosed": \(lidClosed),
      "carafePresent": \(carafe),
      "singleBrewBasketPresent": \(ssBasket),
      "batchBrewBasketPresent": \(batchBasket),
      "showerHeadPresent": false,
      "missingWater": \(missingWater),
      "ibSelectedProfileId": "p0",
      "ibWaterQuantity": 150,
      "brewingProfileId": null,
      "brewingWaterVolumeMl": 150,
      "brewingWaterTemperatureC": null,
      "totalBrewingCycles": 15,
      "totalWaterVolumeL": 8511,
      "chimeVolume": 10,
      "version": 394,
      "unsynced": ["ibSelectedProfileId"],
      "enabledFlags": ["base", "profiles", "notifications", "schedules", "remoteBrewing"],
      "state": \(stateJSON),
      "profiles": \(fullProfilesJSON),
      "schedules": []
    }
    """
}

// MARK: - Test 1: Decode full realistic DeviceState + all 4 profile archetypes (including null pulse fields)

let liveStateJSON = """
{
  "value": "p1",
  "error": null,
  "lid_closed": true,
  "missing_water": false,
  "carafe_present": false,
  "shower_head_present": true,
  "single_brew_basket_present": true,
  "batch_brew_basket_present": false
}
"""
let liveDev = try JSONDecoder().decode(
    DeviceState.self,
    from: Data(makeDeviceJSON(brewing: true, stateJSON: liveStateJSON).utf8)
)
expect(liveDev.brewPhase == .pulse1, "expected pulse1")
expect(liveDev.isActivelyBrewing, "expected actively brewing")
expect(liveDev.basketKind == .singleServe, "expected singleServe basket")
expect(liveDev.authoritativeShowerHeadPresent, "live state.shower_head_present must override top-level false")
expect(abs((liveDev.totalWaterLiters ?? 0) - 8.511) < 1e-6, "expected 8.511 L from 8511 mL")
expect(liveDev.profiles?.count == 4, "embedded profiles should decode all 4 archetypes")

let decodedProfiles = try JSONDecoder().decode([CoffeeProfile].self, from: Data(fullProfilesJSON.utf8))
expect(decodedProfiles.count == 4, "expected 4 profiles")
expect(decodedProfiles[0].isEditable, "Custom profile must be editable")
expect(!decodedProfiles[1].isEditable, "Fellow default Light Roast must be read-only")
expect(!decodedProfiles[2].isEditable && decodedProfiles[2].ssPulseTemperatures.isEmpty, "Cold Brew null pulses must decode cleanly")
expect(!decodedProfiles[3].isEditable, "Drops profile must be read-only")

// MARK: - Test 2: ProfileValidator strict constraints

let validProfile = CoffeeProfile(title: "V60", ratio: 18.0)
try ProfileValidator.validate(validProfile)

do {
    try ProfileValidator.validate(CoffeeProfile(title: "Café V60", ratio: 18.0))
    expect(false, "accented title must fail")
} catch ValidationError.invalidTitle {}

do {
    try ProfileValidator.validate(CoffeeProfile(title: "Bad", ratio: 18.0, ssPulsesNumber: 3, ssPulseTemperatures: [93.0, 91.0]))
    expect(false, "mismatched pulse count must fail")
} catch ValidationError.pulseCountMismatch {}

// MARK: - Test 3: StartSafetyChecker

let readyDev = try JSONDecoder().decode(DeviceState.self, from: Data(makeDeviceJSON().utf8))
expect(StartSafetyChecker.blockingReasons(for: readyDev).isEmpty, "ready device should pass safety checks")

let unsafeDev = try JSONDecoder().decode(
    DeviceState.self,
    from: Data(makeDeviceJSON(firmware: "1.4.0", lidClosed: false, ssBasket: false, batchBasket: true, carafe: false, missingWater: true).utf8)
)
expect(StartSafetyChecker.blockingReasons(for: unsafeDev).count == 4, "unsafe device should report 4 blocking reasons")

// MARK: - Test 4: TelemetrySample target temperature lookup

let sample = TelemetrySample(device: liveDev, activeProfile: validProfile)
expect(sample.targetTemperatureC == 93.0, "pulse_1 target temp should be 93.0")

// MARK: - Test 5: End-to-end FellowAPIClient HTTP contract (login, expired-Bearer 401 refresh, fetchProfiles, startBrew)

let semaphore = DispatchSemaphore(value: 0)
Task.detached {
    do {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        let store = InMemorySessionStore()
        let client = FellowAPIClient(
            baseURL: URL(string: "https://mock.fellow.test/v2")!,
            urlSession: session,
            store: store
        )

        var currentToken = "tok-initial"
        var expireNext = false
        var sawRefreshWithExpiredBearer = false
        var sawPatchDevice = false
        var sawStartConfirm = false

        MockURLProtocol.handler = { req in
            let path = req.url?.path ?? ""
            let query = req.url?.query ?? ""
            let method = req.httpMethod ?? "GET"
            let auth = req.value(forHTTPHeaderField: "Authorization")

            if method == "POST" && path == "/v2/auth/login" {
                return (200, Data(#"{"accessToken":"tok-initial","refreshToken":"ref-123"}"#.utf8))
            }
            if method == "POST" && path == "/v2/auth/refresh-token" {
                // Verify Fellow API v2 quirk: expired accessToken MUST be in Authorization: Bearer header
                expect(auth == "Bearer tok-initial", "refresh-token must send expired Bearer accessToken")
                sawRefreshWithExpiredBearer = true
                currentToken = "tok-refreshed"
                return (201, Data(#"{"accessToken":"tok-refreshed"}"#.utf8))
            }
            if expireNext {
                expireNext = false
                return (401, Data(#"{"message":"Unauthorized"}"#.utf8))
            }
            if auth != "Bearer \(currentToken)" {
                return (401, Data(#"{"message":"Unauthorized"}"#.utf8))
            }
            if method == "GET" && path == "/v2/devices" {
                return (200, Data("[\(makeDeviceJSON())]".utf8))
            }
            if method == "GET" && path == "/v2/devices/dev-1" {
                return (200, Data(makeDeviceJSON().utf8))
            }
            if method == "GET" && path == "/v2/devices/dev-1/profiles" {
                return (200, Data(fullProfilesJSON.utf8))
            }
            if method == "PATCH" && path == "/v2/devices/dev-1" {
                sawPatchDevice = true
                return (204, Data())
            }
            if method == "PATCH" && path == "/v2/devices/dev-1/start" {
                expect(query.contains("confirm=true"), "start must pass confirm=true")
                sawStartConfirm = true
                return (200, Data(#"{"id":"p0","title":"V60","amountOfWater":150,"ratio":18}"#.utf8))
            }
            return (404, Data(#"{"message":"Not Found"}"#.utf8))
        }

        // Login + verify session persisted without password
        let loggedDev = try await client.login(email: "user@example.com", password: "secret-password")
        expect(loggedDev.id == "dev-1", "login should return dev-1")
        let saved = try store.load()
        expect(saved?.accessToken == "tok-initial" && saved?.refreshToken == "ref-123", "session should be stored")

        // Force 401 -> automatic refresh with expired Bearer header -> retry fetchProfiles
        expireNext = true
        let profs = try await client.fetchProfiles()
        expect(sawRefreshWithExpiredBearer, "401 must trigger /auth/refresh-token with expired Bearer header")
        expect(profs.count == 4, "fetchProfiles should decode all 4 profiles after refresh")
        let refreshedToken = try store.load()?.accessToken
        expect(refreshedToken == "tok-refreshed", "refreshed token must be persisted")

        // Start brew (PATCH device + safety check + PATCH start?confirm=true)
        let started = try await client.startBrew(profileId: "p0", waterMl: 150)
        expect(sawPatchDevice && sawStartConfirm, "startBrew must patch device then call start?confirm=true")
        expect(started.title == "V60" && started.amountOfWater == 150, "start response decoded")

        print("ALL 5 TEST SUITES (MODELS, NULLABLE PROFILES, VALIDATION, SAFETY, HTTP CLIENT + 401 REFRESH) PASSED!")
    } catch {
        fputs("FAIL (async): \(error)\n", stderr)
        exit(1)
    }
    semaphore.signal()
}
if semaphore.wait(timeout: .now() + 15) == .timedOut {
    fputs("FAIL: async HTTP test timed out\n", stderr)
    exit(1)
}
