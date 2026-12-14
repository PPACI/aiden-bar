import Foundation

public enum FellowAPIError: Error, LocalizedError, Equatable {
    case notAuthenticated
    case invalidCredentials
    case noSupportedDevice
    case httpError(statusCode: Int, message: String)
    case unsafeToStart([String])
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not signed in to Fellow."
        case .invalidCredentials:
            return "Invalid Fellow email or password."
        case .noSupportedDevice:
            return "No Fellow Aiden brewer found on this account."
        case let .httpError(code, msg):
            return "Fellow API error (HTTP \(code)): \(msg)"
        case let .unsafeToStart(reasons):
            return "Cannot start brew: \(reasons.joined(separator: "; "))"
        case .invalidResponse:
            return "Unexpected response from Fellow API."
        }
    }
}

public actor FellowAPIClient {
    public static let defaultBaseURL = URL(string: "https://l8qtmnc692.execute-api.us-west-2.amazonaws.com/v2")!
    public static let userAgent = "Fellow/5 CFNetwork/1568.300.101 Darwin/24.2.0"

    private let baseURL: URL
    private let urlSession: URLSession
    private let store: SessionStore
    private var session: FellowSession?

    public init(
        baseURL: URL = FellowAPIClient.defaultBaseURL,
        urlSession: URLSession = .shared,
        store: SessionStore = KeychainSessionStore()
    ) {
        self.baseURL = baseURL
        self.urlSession = urlSession
        self.store = store
        self.session = try? store.load()
    }

    public func currentSession() -> FellowSession? {
        session
    }

    public func signOut() throws {
        session = nil
        try store.clear()
    }

    public func login(email: String, password: String, timezone: String = TimeZone.current.identifier) async throws -> DeviceState {
        struct LoginRequest: Encodable {
            let email: String
            let password: String
            let timezone: String
        }
        struct LoginResponse: Decodable {
            let accessToken: String
            let refreshToken: String
        }

        let (status, data) = try await rawRequest(
            method: "POST",
            path: "/auth/login",
            token: nil,
            body: LoginRequest(email: email, password: password, timezone: timezone)
        )
        if status == 400 || status == 401 || status == 403 {
            throw FellowAPIError.invalidCredentials
        }
        guard (200..<300).contains(status) else {
            throw FellowAPIError.httpError(statusCode: status, message: String(data: data, encoding: .utf8) ?? "")
        }
        let tokens = try JSONDecoder().decode(LoginResponse.self, from: data)
        var newSession = FellowSession(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken)
        self.session = newSession

        let devices: [DeviceState] = try await authenticatedJSON(
            method: "GET",
            path: "/devices",
            query: [URLQueryItem(name: "dataType", value: "real")]
        )
        guard let aiden = devices.first else {
            throw FellowAPIError.noSupportedDevice
        }
        newSession.deviceId = aiden.id
        newSession.displayName = aiden.displayName
        self.session = newSession
        try store.save(newSession)
        return aiden
    }

    public func fetchDevice() async throws -> DeviceState {
        let did = try requireDeviceId()
        return try await authenticatedJSON(
            method: "GET",
            path: "/devices/\(did)",
            query: [URLQueryItem(name: "dataType", value: "real")]
        )
    }

    public func fetchProfiles() async throws -> [CoffeeProfile] {
        let did = try requireDeviceId()
        return try await authenticatedJSON(method: "GET", path: "/devices/\(did)/profiles")
    }

    public func createProfile(_ profile: CoffeeProfile) async throws -> CoffeeProfile {
        try ProfileValidator.validate(profile)
        let did = try requireDeviceId()
        return try await authenticatedJSON(
            method: "POST",
            path: "/devices/\(did)/profiles",
            body: profile.toWritePayload()
        )
    }

    public func updateProfile(id: String, profile: CoffeeProfile) async throws {
        try ProfileValidator.validate(profile)
        let did = try requireDeviceId()
        _ = try await authenticatedData(
            method: "PATCH",
            path: "/devices/\(did)/profiles/\(id)",
            body: profile.toWritePayload()
        )
    }

    public func deleteProfile(id: String) async throws {
        let did = try requireDeviceId()
        _ = try await authenticatedData(method: "DELETE", path: "/devices/\(did)/profiles/\(id)")
    }

    public func fetchSchedules() async throws -> [BrewSchedule] {
        let did = try requireDeviceId()
        return try await authenticatedJSON(method: "GET", path: "/devices/\(did)/schedules")
    }

    public func toggleSchedule(id: String, enabled: Bool) async throws {
        struct ToggleBody: Encodable { let enabled: Bool }
        let did = try requireDeviceId()
        _ = try await authenticatedData(
            method: "PATCH",
            path: "/devices/\(did)/schedules/\(id)",
            body: ToggleBody(enabled: enabled)
        )
    }

    public func configureInstantBrew(profileId: String, waterMl: Int) async throws {
        struct PatchBody: Encodable {
            let ibSelectedProfileId: String
            let ibWaterQuantity: Int
        }
        let did = try requireDeviceId()
        _ = try await authenticatedData(
            method: "PATCH",
            path: "/devices/\(did)",
            body: PatchBody(ibSelectedProfileId: profileId, ibWaterQuantity: waterMl)
        )
    }

    public func startBrew(profileId: String? = nil, waterMl: Int? = nil) async throws -> StartBrewResponse {
        let did = try requireDeviceId()
        if let profileId, let waterMl {
            try await configureInstantBrew(profileId: profileId, waterMl: waterMl)
            // Brief sync window for ibWaterQuantity shadow acknowledgement
            try await Task.sleep(for: .seconds(2))
        }
        let latest = try await fetchDevice()
        let issues = StartSafetyChecker.blockingReasons(for: latest)
        if !issues.isEmpty {
            throw FellowAPIError.unsafeToStart(issues)
        }
        return try await authenticatedJSON(
            method: "PATCH",
            path: "/devices/\(did)/start",
            query: [URLQueryItem(name: "confirm", value: "true")]
        )
    }

    // MARK: - Internal HTTP & Refresh

    private func requireDeviceId() throws -> String {
        guard let did = session?.deviceId else {
            throw FellowAPIError.notAuthenticated
        }
        return did
    }

    private func refreshAccessToken() async -> Bool {
        guard var current = session else { return false }
        struct RefreshBody: Encodable { let refreshToken: String }
        struct RefreshResponse: Decodable {
            let accessToken: String
            let refreshToken: String?
        }

        // Fellow API v2 requires the expired accessToken in Authorization: Bearer
        guard let (status, data) = try? await rawRequest(
            method: "POST",
            path: "/auth/refresh-token",
            token: current.accessToken,
            body: RefreshBody(refreshToken: current.refreshToken)
        ), (200..<300).contains(status),
            let parsed = try? JSONDecoder().decode(RefreshResponse.self, from: data)
        else {
            return false
        }

        current.accessToken = parsed.accessToken
        if let nextRefresh = parsed.refreshToken {
            current.refreshToken = nextRefresh
        }
        self.session = current
        try? store.save(current)
        return true
    }

    private func authenticatedJSON<T: Decodable>(
        method: String,
        path: String,
        query: [URLQueryItem] = []
    ) async throws -> T {
        let data = try await authenticatedData(method: method, path: path, query: query, body: Optional<Int>.none)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func authenticatedJSON<T: Decodable, B: Encodable>(
        method: String,
        path: String,
        query: [URLQueryItem] = [],
        body: B
    ) async throws -> T {
        let data = try await authenticatedData(method: method, path: path, query: query, body: body)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func authenticatedData<B: Encodable>(
        method: String,
        path: String,
        query: [URLQueryItem] = [],
        body: B? = Optional<Int>.none
    ) async throws -> Data {
        guard let token = session?.accessToken else {
            throw FellowAPIError.notAuthenticated
        }
        var (status, data) = try await rawRequest(method: method, path: path, query: query, token: token, body: body)
        if status == 401, await refreshAccessToken(), let fresh = session?.accessToken {
            (status, data) = try await rawRequest(method: method, path: path, query: query, token: fresh, body: body)
        }
        if status == 401 {
            throw FellowAPIError.notAuthenticated
        }
        guard (200..<300).contains(status) else {
            throw FellowAPIError.httpError(statusCode: status, message: String(data: data, encoding: .utf8) ?? "")
        }
        return data
    }

    private func rawRequest<B: Encodable>(
        method: String,
        path: String,
        query: [URLQueryItem] = [],
        token: String?,
        body: B?
    ) async throws -> (Int, Data) {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        if !query.isEmpty {
            components?.queryItems = query
        }
        guard let url = components?.url else {
            throw FellowAPIError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await urlSession.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FellowAPIError.invalidResponse
        }
        return (http.statusCode, data)
    }
}
