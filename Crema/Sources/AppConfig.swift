import Foundation
import Security
import SwiftUI
import UIKit

enum ServerMode: String, CaseIterable, Identifiable {
    case remote
    case lan
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .remote: return "coffee.tavishj.site (HTTPS)"
        case .lan: return "Local Pi LAN (:8787)"
        case .custom: return "Custom URL"
        }
    }

    var defaultURL: String {
        switch self {
        case .remote: return "https://coffee.tavishj.site"
        case .lan: return "http://10.0.1.15:8787"
        case .custom: return "https://coffee.tavishj.site"
        }
    }
}

enum KeychainHelper {
    private static let service = "com.tavishj.crema"
    private static let tokenAccount = "session_token"

    static func saveToken(_ token: String) {
        guard let data = token.data(using: .utf8) else { return }
        deleteToken()
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: tokenAccount,
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func loadToken() -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: tokenAccount,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne,
        ]
        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func deleteToken() {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: tokenAccount,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    @AppStorage("crema.serverMode") var serverModeRaw: String = ServerMode.remote.rawValue {
        didSet { objectWillChange.send() }
    }

    @AppStorage("crema.customServerURL") var customServerURL: String = "https://coffee.tavishj.site" {
        didSet { objectWillChange.send() }
    }

    var serverMode: ServerMode {
        get { ServerMode(rawValue: serverModeRaw) ?? .remote }
        set { serverModeRaw = newValue.rawValue }
    }

    var baseURL: URL {
        let raw: String
        switch serverMode {
        case .remote:
            raw = ServerMode.remote.defaultURL
        case .lan:
            raw = ServerMode.lan.defaultURL
        case .custom:
            let trimmed = customServerURL.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
                raw = trimmed
            } else {
                raw = trimmed.isEmpty ? ServerMode.remote.defaultURL : "https://" + trimmed
            }
        }
        let cleaned = raw.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return URL(string: cleaned) ?? URL(string: "https://coffee.tavishj.site")!
    }
}

enum AppVersion {
    static var currentString: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    static var currentBuild: Int {
        Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1") ?? 1
    }
}

enum CremaTheme {
    static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    static let cream = adaptive(
        light: UIColor(red: 0.961, green: 0.933, blue: 0.890, alpha: 1), // #F5EEE3
        dark: UIColor(red: 0.086, green: 0.067, blue: 0.055, alpha: 1)   // #16110E
    )
    static let creamDeep = adaptive(
        light: UIColor(red: 0.929, green: 0.886, blue: 0.820, alpha: 1), // #EDE2D1
        dark: UIColor(red: 0.145, green: 0.114, blue: 0.094, alpha: 1)   // #251D18
    )
    static let paper = adaptive(
        light: UIColor(red: 1.000, green: 0.988, blue: 0.969, alpha: 1), // #FFFCF7
        dark: UIColor(red: 0.122, green: 0.094, blue: 0.078, alpha: 1)   // #1F1814
    )
    static let ink = adaptive(
        light: UIColor(red: 0.169, green: 0.106, blue: 0.071, alpha: 1), // #2B1B12
        dark: UIColor(red: 0.965, green: 0.925, blue: 0.875, alpha: 1)   // #F6ECDF
    )
    static let inkSoft = adaptive(
        light: UIColor(red: 0.345, green: 0.271, blue: 0.212, alpha: 1), // #584536
        dark: UIColor(red: 0.820, green: 0.761, blue: 0.702, alpha: 1)
    )
    static let muted = adaptive(
        light: UIColor(red: 0.486, green: 0.420, blue: 0.361, alpha: 1), // #7C6B5C
        dark: UIColor(red: 0.616, green: 0.549, blue: 0.490, alpha: 1)
    )
    static let line = adaptive(
        light: UIColor(red: 0.169, green: 0.106, blue: 0.071, alpha: 0.12),
        dark: UIColor(red: 0.965, green: 0.925, blue: 0.875, alpha: 0.12)
    )
    // Exact website clay (#B1552F), hero dark espresso (#2E1D14), olive (#6D7355)
    static let copper = adaptive(
        light: UIColor(red: 0.694, green: 0.333, blue: 0.184, alpha: 1), // #B1552F
        dark: UIColor(red: 0.769, green: 0.412, blue: 0.247, alpha: 1)   // #C4693F
    )
    static let clayDeep = Color(red: 0.561, green: 0.247, blue: 0.118)   // #8F3F1E
    static let clayWash = adaptive(
        light: UIColor(red: 0.961, green: 0.890, blue: 0.847, alpha: 1), // #F5E3D8
        dark: UIColor(red: 0.769, green: 0.412, blue: 0.247, alpha: 0.18)
    )
    static let espressoHero = Color(red: 0.180, green: 0.114, blue: 0.078) // #2E1D14
    static let espressoText = Color(red: 0.965, green: 0.925, blue: 0.875) // #F6ECDF
    static let heroClay = Color(red: 0.769, green: 0.412, blue: 0.247)     // #C4693F
    static let olive = adaptive(
        light: UIColor(red: 0.427, green: 0.451, blue: 0.333, alpha: 1), // #6D7355
        dark: UIColor(red: 0.588, green: 0.639, blue: 0.451, alpha: 1)
    )
    static let oliveWash = adaptive(
        light: UIColor(red: 0.918, green: 0.922, blue: 0.867, alpha: 1), // #EAEBDD
        dark: UIColor(red: 0.427, green: 0.451, blue: 0.333, alpha: 0.22)
    )
    static let okGreen = adaptive(
        light: UIColor(red: 0.196, green: 0.451, blue: 0.267, alpha: 1),
        dark: UIColor(red: 0.400, green: 0.741, blue: 0.490, alpha: 1)
    )
    static let warnAmber = adaptive(
        light: UIColor(red: 0.690, green: 0.361, blue: 0.118, alpha: 1),
        dark: UIColor(red: 0.922, green: 0.620, blue: 0.314, alpha: 1)
    )
}

enum CremaTab: Hashable {
    case dashboard
    case log
    case history
    case beans
    case settings
}

struct LogPrefill: Equatable, Identifiable {
    let id = UUID()
    var method: String?
    var beanId: Int?
    var styleId: String?
    var autoStartTimer: Bool = false
    var isCafe: Bool = false
    var fromShotId: Int?
}

enum CremaDeepLink {
    case tab(CremaTab)
    case log(LogPrefill)
    case oauthCode(String)

    static func parse(_ url: URL) -> CremaDeepLink? {
        guard url.scheme?.lowercased() == "crema" else { return nil }
        let host = (url.host ?? "").lowercased()
        let pathParts = url.pathComponents.filter { $0 != "/" }
        let target = !host.isEmpty ? host : (pathParts.first?.lowercased() ?? "")
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let items = Dictionary(
            (components?.queryItems ?? []).map { ($0.name.lowercased(), $0.value ?? "") },
            uniquingKeysWith: { _, new in new }
        )

        if target == "auth", let code = items["code"], !code.isEmpty {
            return .oauthCode(code)
        }
        if target == "log" || target == "cafe" {
            let timerVal = (items["timer"] ?? "").lowercased()
            let prefill = LogPrefill(
                method: items["method"]?.isEmpty == false ? items["method"]?.lowercased() : nil,
                beanId: items["bean"].flatMap(Int.init),
                styleId: items["style"]?.isEmpty == false ? items["style"]?.lowercased() : nil,
                autoStartTimer: timerVal == "1" || timerVal == "true",
                isCafe: target == "cafe",
                fromShotId: items["from"].flatMap(Int.init)
            )
            return .log(prefill)
        }
        switch target {
        case "dashboard", "home": return .tab(.dashboard)
        case "history", "shots": return .tab(.history)
        case "beans": return .tab(.beans)
        case "settings": return .tab(.settings)
        default: return nil
        }
    }
}
