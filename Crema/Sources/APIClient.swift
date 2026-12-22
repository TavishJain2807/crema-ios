import AuthenticationServices
import Foundation
import SwiftUI
import UIKit

enum CremaAPIError: LocalizedError {
    case invalidURL
    case unauthorized(String)
    case httpError(Int, String)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid Crema server address."
        case .unauthorized(let msg): return msg
        case .httpError(_, let msg): return msg
        case .network(let err): return err.localizedDescription
        }
    }
}

private struct ErrorEnvelope: Decodable {
    var error: String?
}

final class CremaAPIClient {
    static let shared = CremaAPIClient()

    private let session: URLSession
    private let settings = AppSettings.shared
    private(set) var token: String?

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 120
        cfg.httpShouldSetCookies = false
        self.session = URLSession(configuration: cfg)
        self.token = KeychainHelper.loadToken()
    }

    func setToken(_ token: String?) {
        self.token = token
        if let token, !token.isEmpty {
            KeychainHelper.saveToken(token)
        } else {
            KeychainHelper.deleteToken()
        }
    }

    private func makeRequest(path: String, method: String = "GET", jsonBody: [String: Any]? = nil, authenticated: Bool = true) throws -> URLRequest {
        let base = settings.baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let fullPath = path.hasPrefix("/") ? path : "/" + path
        guard let url = URL(string: base + fullPath) else {
            throw CremaAPIError.invalidURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if authenticated, let tok = token, !tok.isEmpty {
            req.setValue("Bearer \(tok)", forHTTPHeaderField: "Authorization")
        }
        if let jsonBody {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: jsonBody, options: [])
        }
        return req
    }

    private func perform<T: Decodable>(_ req: URLRequest, as type: T.Type) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: req)
        } catch {
            throw CremaAPIError.network(error)
        }
        guard let http = response as? HTTPURLResponse else {
            throw CremaAPIError.httpError(0, "Unexpected response from server.")
        }
        if http.statusCode == 401 {
            let msg = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data).error) ?? "Please sign in again."
            throw CremaAPIError.unauthorized(msg)
        }
        if http.statusCode < 200 || http.statusCode >= 300 {
            let msg = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data).error) ?? "Request failed (HTTP \(http.statusCode))."
            throw CremaAPIError.httpError(http.statusCode, msg)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func performRaw(_ req: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: req)
        } catch {
            throw CremaAPIError.network(error)
        }
        guard let http = response as? HTTPURLResponse else {
            throw CremaAPIError.httpError(0, "Unexpected response.")
        }
        if http.statusCode == 401 {
            throw CremaAPIError.unauthorized("Please sign in again.")
        }
        if http.statusCode < 200 || http.statusCode >= 300 {
            let msg = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data).error) ?? "HTTP \(http.statusCode)"
            throw CremaAPIError.httpError(http.statusCode, msg)
        }
        return data
    }

    // MARK: - Auth

    func googleEnabled() async -> Bool {
        guard let req = try? makeRequest(path: "/api/auth/google/enabled", authenticated: false) else { return false }
        return (try? await perform(req, as: GoogleEnabledResponse.self).enabled) ?? false
    }

    func googleStartURL() -> URL? {
        let base = settings.baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return URL(string: base + "/api/auth/google?native=1")
    }

    func exchangeGoogleCode(_ code: String) async throws -> AuthResponse {
        let req = try makeRequest(path: "/api/auth/google/exchange", method: "POST", jsonBody: ["code": code], authenticated: false)
        let res = try await perform(req, as: AuthResponse.self)
        if let tok = res.token { setToken(tok) }
        return res
    }

    func login(email: String, password: String) async throws -> AuthResponse {
        let req = try makeRequest(
            path: "/api/auth/login",
            method: "POST",
            jsonBody: ["email": email, "password": password],
            authenticated: false
        )
        let res = try await perform(req, as: AuthResponse.self)
        if let tok = res.token { setToken(tok) }
        return res
    }

    func register(name: String, email: String, password: String) async throws -> AuthResponse {
        let req = try makeRequest(
            path: "/api/auth/register",
            method: "POST",
            jsonBody: ["name": name, "email": email, "password": password],
            authenticated: false
        )
        let res = try await perform(req, as: AuthResponse.self)
        if let tok = res.token { setToken(tok) }
        return res
    }

    func logout() async {
        if let req = try? makeRequest(path: "/api/auth/logout", method: "POST") {
            _ = try? await session.data(for: req)
        }
        setToken(nil)
    }

    // MARK: - Profile & Settings

    func fetchMe() async throws -> CremaUser {
        let req = try makeRequest(path: "/api/me")
        return try await perform(req, as: MeResponse.self).user
    }

    func updateName(_ name: String) async throws -> CremaUser {
        let req = try makeRequest(path: "/api/me", method: "PATCH", jsonBody: ["name": name])
        return try await perform(req, as: MeResponse.self).user
    }

    func updatePreferences(_ prefs: [String: Any]) async throws -> CremaUser {
        let req = try makeRequest(path: "/api/me", method: "PATCH", jsonBody: ["preferences": prefs])
        return try await perform(req, as: MeResponse.self).user
    }

    func updatePassword(current: String, next: String) async throws -> CremaUser {
        let req = try makeRequest(path: "/api/me", method: "PATCH", jsonBody: [
            "current_password": current,
            "password": next,
        ])
        return try await perform(req, as: MeResponse.self).user
    }

    func fetchReadTokenStatus() async throws -> ReadTokenStatus {
        let req = try makeRequest(path: "/api/settings/read-token")
        return try await perform(req, as: ReadTokenStatus.self)
    }

    func issueReadToken() async throws -> String {
        let req = try makeRequest(path: "/api/settings/read-token", method: "POST")
        return try await perform(req, as: ReadTokenCreated.self).token
    }

    func revokeReadToken() async throws -> ReadTokenStatus {
        let req = try makeRequest(path: "/api/settings/read-token", method: "DELETE")
        return try await perform(req, as: ReadTokenStatus.self)
    }

    func fetchAdminRegistration() async throws -> AdminRegistrationResponse {
        let req = try makeRequest(path: "/api/admin/registration")
        return try await perform(req, as: AdminRegistrationResponse.self)
    }

    func setRegistrationApproval(_ enabled: Bool) async throws {
        let req = try makeRequest(path: "/api/admin/registration", method: "POST", jsonBody: ["registration_approval": enabled])
        _ = try await performRaw(req)
    }

    func handlePendingUser(id: Int, approve: Bool) async throws {
        let action = approve ? "approve" : "reject"
        let req = try makeRequest(path: "/api/admin/users/\(id)/\(action)", method: "POST")
        _ = try await performRaw(req)
    }

    // MARK: - Homelab Coffee Bar

    func fetchCoffeeBar() async throws -> CoffeeBarState {
        let req = try makeRequest(path: "/api/admin/coffee-bar")
        return try await perform(req, as: CoffeeBarState.self)
    }

    func updateCoffeeBar(_ body: [String: Any]) async throws -> CoffeeBarState {
        let req = try makeRequest(path: "/api/admin/coffee-bar", method: "POST", jsonBody: body)
        let res = try await perform(req, as: CoffeeBarPostResponse.self)
        if let st = res.state { return st }
        return try await fetchCoffeeBar()
    }

    // MARK: - Beans

    func fetchBeans() async throws -> [Bean] {
        let req = try makeRequest(path: "/api/beans")
        return try await perform(req, as: BeansResponse.self).beans
    }

    func createBean(_ body: [String: Any]) async throws -> Bean {
        let req = try makeRequest(path: "/api/beans", method: "POST", jsonBody: body)
        return try await perform(req, as: BeanResponse.self).bean
    }

    func updateBean(id: Int, body: [String: Any]) async throws -> Bean {
        let req = try makeRequest(path: "/api/beans/\(id)", method: "PATCH", jsonBody: body)
        return try await perform(req, as: BeanResponse.self).bean
    }

    func deleteBean(id: Int) async throws {
        let req = try makeRequest(path: "/api/beans/\(id)", method: "DELETE")
        _ = try await performRaw(req)
    }

    // MARK: - Shots & Stats

    func fetchShots(limit: Int = 300) async throws -> [Shot] {
        let req = try makeRequest(path: "/api/shots?limit=\(limit)")
        return try await perform(req, as: ShotsResponse.self).shots
    }

    func createShot(_ body: [String: Any]) async throws -> Shot {
        let req = try makeRequest(path: "/api/shots", method: "POST", jsonBody: body)
        return try await perform(req, as: ShotResponse.self).shot
    }

    func updateShot(id: Int, body: [String: Any]) async throws -> Shot {
        let req = try makeRequest(path: "/api/shots/\(id)", method: "PATCH", jsonBody: body)
        return try await perform(req, as: ShotResponse.self).shot
    }

    func deleteShot(id: Int) async throws {
        let req = try makeRequest(path: "/api/shots/\(id)", method: "DELETE")
        _ = try await performRaw(req)
    }

    func uploadShotPhoto(shotId: Int, image: UIImage) async throws -> Shot {
        let pair = image.cremaEncodedPair()
        let req = try makeRequest(path: "/api/shots/\(shotId)/photo", method: "POST", jsonBody: pair)
        return try await perform(req, as: ShotResponse.self).shot
    }

    func deleteShotPhoto(shotId: Int) async throws {
        let req = try makeRequest(path: "/api/shots/\(shotId)/photo", method: "DELETE")
        _ = try await performRaw(req)
    }

    func fetchStats() async throws -> CremaStats {
        let req = try makeRequest(path: "/api/stats")
        return try await perform(req, as: CremaStats.self)
    }

    func fetchAppLatest() async -> AppLatestResponse? {
        guard let req = try? makeRequest(path: "/api/app/latest", authenticated: false) else { return nil }
        return try? await perform(req, as: AppLatestResponse.self)
    }

    // MARK: - Image Fetching

    func fetchImageData(relativePath: String) async throws -> Data {
        let req = try makeRequest(path: relativePath)
        return try await performRaw(req)
    }
}

extension UIImage {
    func resizedMaxSide(_ maxSide: CGFloat) -> UIImage {
        let scale = min(1.0, maxSide / max(size.width, size.height))
        if scale >= 1.0 { return self }
        let newSize = CGSize(width: max(1, (size.width * scale).rounded()), height: max(1, (size.height * scale).rounded()))
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    func cremaEncodedPair() -> [String: Any] {
        let fullImg = resizedMaxSide(1400)
        let thumbImg = resizedMaxSide(440)
        let fullData = fullImg.jpegData(compressionQuality: 0.82) ?? Data()
        let thumbData = thumbImg.jpegData(compressionQuality: 0.72) ?? fullData
        return [
            "full": "data:image/jpeg;base64," + fullData.base64EncodedString(),
            "thumb": "data:image/jpeg;base64," + thumbData.base64EncodedString(),
            "width": Int(fullImg.size.width),
            "height": Int(fullImg.size.height),
        ]
    }
}

final class GoogleOAuthCoordinator: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }

    @MainActor
    func signIn(startURL: URL) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: startURL,
                callbackURLScheme: "crema"
            ) { callbackURL, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let callbackURL,
                      let items = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems,
                      let code = items.first(where: { $0.name == "code" })?.value,
                      !code.isEmpty else {
                    continuation.resume(throwing: CremaAPIError.httpError(400, "Google sign-in did not complete."))
                    return
                }
                continuation.resume(returning: code)
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }
    }
}
