import Foundation

// MARK: - Auth & User

struct UserPreferences: Codable, Equatable {
    var machine: String?
    var grinder: String?
    var basket: String?
    var doseG: Double?
    var yieldG: Double?
    var tempC: Double?
    var milkType: String?
    var milkVolumeMl: Double?
    var espressoStyle: String?

    enum CodingKeys: String, CodingKey {
        case machine, grinder, basket
        case doseG = "dose_g"
        case yieldG = "yield_g"
        case tempC = "temp_c"
        case milkType = "milk_type"
        case milkVolumeMl = "milk_volume_ml"
        case espressoStyle = "espresso_style"
    }
}

struct AvatarRef: Codable, Equatable {
    var url: String
    var addedAt: String?

    enum CodingKeys: String, CodingKey {
        case url
        case addedAt = "added_at"
    }
}

struct CremaUser: Codable, Equatable, Identifiable {
    var id: Int
    var email: String
    var name: String
    var preferences: UserPreferences?
    var avatar: AvatarRef?
    var createdAt: String?
    var admin: Bool?
    var registrationApproval: Bool?

    enum CodingKeys: String, CodingKey {
        case id, email, name, preferences, avatar, admin
        case createdAt = "created_at"
        case registrationApproval = "registration_approval"
    }
}

struct AuthResponse: Codable {
    var user: CremaUser?
    var token: String?
    var pending: Bool?
    var message: String?
}

struct MeResponse: Codable {
    var user: CremaUser
}

struct GoogleEnabledResponse: Codable {
    var enabled: Bool
}

struct GoogleLinkStatusResponse: Codable {
    var linked: Bool?
    var enabled: Bool?
    var email: String?
}

struct ReadTokenStatus: Codable {
    var active: Bool
    var createdAt: String?
    var lastUsedAt: String?

    enum CodingKeys: String, CodingKey {
        case active
        case createdAt = "created_at"
        case lastUsedAt = "last_used_at"
    }
}

struct ReadTokenCreated: Codable {
    var token: String
}

struct AdminPendingUser: Codable, Identifiable {
    var id: Int
    var name: String
    var email: String
    var createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email
        case createdAt = "created_at"
    }
}

struct AdminRegistrationResponse: Codable {
    var registrationApproval: Bool
    var pending: [AdminPendingUser]

    enum CodingKeys: String, CodingKey {
        case registrationApproval = "registration_approval"
        case pending
    }
}

// MARK: - Beans

struct Bean: Codable, Identifiable, Equatable, Hashable {
    var id: Int
    var name: String
    var roaster: String
    var origin: String
    var process: String
    var varietal: String
    var roastLevel: String
    var roastDate: String
    var notes: String
    var bagSizeG: Double?
    var archived: Bool
    var createdAt: String
    var shotCount: Int?
    var usedG: Double?
    var remainingG: Double?
    var shotsLeft: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, roaster, origin, process, varietal, notes, archived
        case roastLevel = "roast_level"
        case roastDate = "roast_date"
        case bagSizeG = "bag_size_g"
        case createdAt = "created_at"
        case shotCount = "shot_count"
        case usedG = "used_g"
        case remainingG = "remaining_g"
        case shotsLeft = "shots_left"
    }

    var daysOffRoast: Int? {
        guard !roastDate.isEmpty else { return nil }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.timeZone = TimeZone.current
        guard let d = df.date(from: roastDate) else { return nil }
        return Calendar.current.dateComponents([.day], from: d, to: Date()).day
    }

    var roastAgeBadge: String? {
        guard let days = daysOffRoast, days >= 0 else { return nil }
        if days < 6 { return "Day \(days) · resting" }
        if days <= 28 { return "Day \(days) · peak" }
        return "Day \(days) off roast"
    }
}

struct BeansResponse: Codable {
    var beans: [Bean]
}

struct BeanResponse: Codable {
    var bean: Bean
}

// MARK: - Shots

struct ShotPhoto: Codable, Equatable, Hashable {
    var url: String
    var thumbUrl: String
    var width: Int?
    var height: Int?
    var addedAt: String?

    enum CodingKeys: String, CodingKey {
        case url, width, height
        case thumbUrl = "thumb_url"
        case addedAt = "added_at"
    }
}

struct Shot: Codable, Identifiable, Equatable, Hashable {
    var id: Int
    var beanId: Int?
    var beanName: String?
    var beanRoaster: String?
    var method: String
    var doseG: Double?
    var yieldG: Double?
    var timeS: Double?
    var grind: String
    var tempC: Double?
    var pressureBar: Double?
    var preinfusionS: Double?
    var tds: Double?
    var ey: Double?
    var milkType: String
    var milkVolumeMl: Double?
    var rating: Int?
    var acidity: Int?
    var body: Int?
    var sweetness: Int?
    var bitterness: Int?
    var aftertaste: Int?
    var flavorTags: [String]
    var tastingNotes: String
    var notes: String
    var machine: String
    var grinder: String
    var basket: String
    var favorite: Bool
    var isCafe: Bool
    var cafeName: String
    var drinkName: String
    var brewedAt: String
    var createdAt: String
    var updatedAt: String
    var photo: ShotPhoto?

    enum CodingKeys: String, CodingKey {
        case id, method, grind, tds, ey, rating, acidity, body, sweetness, bitterness, aftertaste, notes, machine, grinder, basket, favorite, photo
        case beanId = "bean_id"
        case beanName = "bean_name"
        case beanRoaster = "bean_roaster"
        case doseG = "dose_g"
        case yieldG = "yield_g"
        case timeS = "time_s"
        case tempC = "temp_c"
        case pressureBar = "pressure_bar"
        case preinfusionS = "preinfusion_s"
        case milkType = "milk_type"
        case milkVolumeMl = "milk_volume_ml"
        case flavorTags = "flavor_tags"
        case tastingNotes = "tasting_notes"
        case isCafe = "is_cafe"
        case cafeName = "cafe_name"
        case drinkName = "drink_name"
        case brewedAt = "brewed_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var ratioValue: Double? {
        guard let d = doseG, let y = yieldG, d > 0, y > 0 else { return nil }
        return y / d
    }

    var ratioText: String? {
        guard let r = ratioValue else { return nil }
        return r >= 10 ? "1:\(Int(r.rounded()))" : String(format: "1:%.1f", r)
    }

    var flowRate: Double? {
        guard let y = yieldG, let t = timeS, y > 0, t > 0 else { return nil }
        return y / t
    }

    var brewedDate: Date? {
        ISO8601DateFormatter.cremaParse(brewedAt)
    }

    var displayTitle: String {
        if isCafe {
            if !drinkName.isEmpty { return drinkName }
            if !cafeName.isEmpty { return cafeName }
            return "Café coffee"
        }
        if let bn = beanName, !bn.isEmpty { return bn }
        return method.capitalized
    }
}

struct ShotsResponse: Codable {
    var shots: [Shot]
    var hasMore: Bool?

    enum CodingKeys: String, CodingKey {
        case shots
        case hasMore = "has_more"
    }
}

struct ShotResponse: Codable {
    var shot: Shot
    var duplicate: Bool?
}

// MARK: - Stats & App Updates

struct StreakStats: Codable {
    var current: Int
    var longest: Int
}

struct DailySeriesPoint: Codable, Identifiable {
    var date: String
    var count: Int
    var id: String { date }
}

struct MethodCount: Codable, Identifiable {
    var method: String
    var count: Int
    var id: String { method }
}

struct TagCount: Codable, Identifiable {
    var tag: String
    var count: Int
    var id: String { tag }
}

struct FavoriteBeanSummary: Codable {
    var name: String
    var roaster: String
    var count: Int
}

struct CremaStats: Codable {
    var totalShots: Int
    var cafeShots: Int
    var weekShots: Int
    var avgRating: Double?
    var avgDose: Double?
    var avgYield: Double?
    var avgTime: Double?
    var beanCount: Int
    var series: [DailySeriesPoint]
    var streak: StreakStats
    var methods: [MethodCount]
    var topTags: [TagCount]
    var favoriteBean: FavoriteBeanSummary?
    var bestShot: Shot?
    var lastShot: Shot?

    enum CodingKeys: String, CodingKey {
        case series, streak, methods
        case totalShots = "total_shots"
        case cafeShots = "cafe_shots"
        case weekShots = "week_shots"
        case avgRating = "avg_rating"
        case avgDose = "avg_dose"
        case avgYield = "avg_yield"
        case avgTime = "avg_time"
        case beanCount = "bean_count"
        case topTags = "top_tags"
        case favoriteBean = "favorite_bean"
        case bestShot = "best_shot"
        case lastShot = "last_shot"
    }
}

struct AppReleaseInfo: Codable {
    var version: String
    var build: Int
    var size: Int?
    var sha256: String?
    var notes: String?
    var date: String?
}

struct AppLatestResponse: Codable {
    var ok: Bool?
    var altstoreSourceUrl: String?
    var sidestoreAddUrl: String?
    var altstoreAddUrl: String?
    var ios: AppReleaseInfo?
    var ipaUrl: String?

    enum CodingKeys: String, CodingKey {
        case ok, ios
        case altstoreSourceUrl = "altstore_source_url"
        case sidestoreAddUrl = "sidestore_add_url"
        case altstoreAddUrl = "altstore_add_url"
        case ipaUrl = "ipa_url"
    }
}

// MARK: - Domain Constants & Dial-In Coach

enum CremaDomain {
    static let methods = ["espresso", "latte", "cappuccino", "flat white", "filter", "cold brew", "other"]
    static let espressoMethods: Set<String> = ["espresso", "latte", "cappuccino", "flat white"]
    static let milkMethods: Set<String> = ["latte", "cappuccino", "flat white"]
    static let roastLevels = ["", "light", "medium-light", "medium", "medium-dark", "dark"]
    static let milkTypes = ["", "Whole milk", "Semi-skimmed", "Oat", "Almond", "Soy", "Coconut", "Lactose-free", "Other"]
    static let flavorTags = [
        "chocolate", "caramel", "hazelnut", "almond", "berry", "cherry",
        "citrus", "floral", "jasmine", "stone fruit", "molasses", "spice",
        "vanilla", "creamy", "bright", "syrupy"
    ]

    struct EspressoStyle: Identifiable, Hashable {
        let id: String
        let label: String
        let dose: Double
        let yield: Double
        let time: Double
        let ratioRange: ClosedRange<Double>
        let timeWindow: ClosedRange<Double>
        let expectedFlow: Double

        var recipeSubtitle: String {
            let r = yield / dose
            return "\(label) · \(Int(dose))g in · \(Int(yield))g out · 1:\(String(format: "%.1f", r)) · \(Int(time))s"
        }
    }

    static let espressoStyles: [EspressoStyle] = [
        EspressoStyle(id: "ristretto", label: "Ristretto", dose: 18, yield: 25, time: 24, ratioRange: 1.15...1.6, timeWindow: 18...28, expectedFlow: 1.1),
        EspressoStyle(id: "single", label: "Single", dose: 9, yield: 18, time: 26, ratioRange: 1.8...2.2, timeWindow: 22...32, expectedFlow: 0.72),
        EspressoStyle(id: "double", label: "Double", dose: 18, yield: 36, time: 28, ratioRange: 1.8...2.2, timeWindow: 25...32, expectedFlow: 1.3),
        EspressoStyle(id: "lungo", label: "Lungo", dose: 18, yield: 54, time: 38, ratioRange: 2.5...3.5, timeWindow: 32...45, expectedFlow: 1.3),
    ]

    static func style(id: String?) -> EspressoStyle? {
        guard let id, !id.isEmpty else { return nil }
        return espressoStyles.first { $0.id == id }
    }

    struct DialInNote: Identifiable {
        enum Kind { case ok, warn, tip }
        let id = UUID()
        let kind: Kind
        let text: String
    }

    static func dialInNotes(dose: Double?, yield: Double?, time: Double?, method: String, styleId: String?) -> [DialInNote] {
        var notes: [DialInNote] = []
        let ratioVal: Double? = (dose ?? 0) > 0 && (yield ?? 0) > 0 ? yield! / dose! : nil
        let isEspresso = espressoMethods.contains(method.lowercased())

        func ratioText(_ v: Double) -> String {
            v >= 10 ? "1:\(Int(v.rounded()))" : String(format: "1:%.1f", v)
        }

        if !isEspresso {
            if method.lowercased() == "filter", let r = ratioVal {
                if r < 12 {
                    notes.append(DialInNote(kind: .warn, text: "\(ratioText(r)) is strong for filter. Pour-over typically lands around 1:15 to 1:17."))
                } else if r > 18 {
                    notes.append(DialInNote(kind: .warn, text: "\(ratioText(r)) is thin for filter. Try tightening to 1:15–1:17."))
                } else {
                    notes.append(DialInNote(kind: .ok, text: "\(ratioText(r)) sits nicely in the filter range."))
                }
            }
            return notes
        }

        let style = style(id: styleId)
        let ratioRange = style?.ratioRange ?? (1.7...2.4)
        let timeWin = style?.timeWindow ?? (24.0...33.0)
        let expectedFlow = style?.expectedFlow ?? 1.3
        let label = style?.label.lowercased() ?? "espresso"

        if let r = ratioVal {
            if r < ratioRange.lowerBound {
                notes.append(DialInNote(kind: .warn, text: "\(ratioText(r)) is short for a \(label). Let it run longer — short pulls can taste sharp."))
            } else if r > ratioRange.upperBound {
                notes.append(DialInNote(kind: .warn, text: "\(ratioText(r)) is long for a \(label). Stop earlier to keep bitterness out."))
            } else {
                notes.append(DialInNote(kind: .ok, text: "\(ratioText(r)) is right in the \(label) sweet spot."))
            }
        }

        if let t = time, t > 0 {
            if t < timeWin.lowerBound {
                notes.append(DialInNote(kind: .warn, text: "\(String(format: "%.1f", t))s is quick (\(Int(timeWin.lowerBound))–\(Int(timeWin.upperBound))s target). Grind slightly finer."))
            } else if t > timeWin.upperBound {
                notes.append(DialInNote(kind: .warn, text: "\(String(format: "%.1f", t))s runs long. Coarsen a notch or check puck prep."))
            } else {
                notes.append(DialInNote(kind: .ok, text: "\(String(format: "%.1f", t))s sits squarely in the pull window."))
            }
        }

        if let r = ratioVal, let t = time, t > 0 {
            let fast = t < timeWin.lowerBound
            let slow = t > timeWin.upperBound
            let short = r < ratioRange.lowerBound
            let long = r > ratioRange.upperBound
            if fast && short {
                notes.append(DialInNote(kind: .tip, text: "Fast + short points to grind: go finer before touching dose."))
            } else if slow && long {
                notes.append(DialInNote(kind: .tip, text: "Slow + long: coarsen grind and cut the shot earlier."))
            } else if fast && long {
                notes.append(DialInNote(kind: .tip, text: "Fast + long means grind is too coarse — tightening it fixes both."))
            } else if slow && short {
                notes.append(DialInNote(kind: .tip, text: "Slow + short suggests channeling or choking — refine WDT/tamp before grinding coarser."))
            } else if let y = yield, y > 0 {
                let flow = y / t
                if flow > expectedFlow * 1.35 {
                    notes.append(DialInNote(kind: .tip, text: String(format: "Flow is brisk at %.1f g/s — watch for channeling.", flow)))
                }
            }
        }
        return notes
    }

    static func headline(for shot: Shot, styleId: String?) -> DialInNote? {
        guard !shot.isCafe else { return nil }
        return dialInNotes(dose: shot.doseG, yield: shot.yieldG, time: shot.timeS, method: shot.method, styleId: styleId)
            .first { $0.kind == .tip || $0.kind == .warn }
            ?? dialInNotes(dose: shot.doseG, yield: shot.yieldG, time: shot.timeS, method: shot.method, styleId: styleId).first
    }
}

extension ISO8601DateFormatter {
    static let cremaFull: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static let cremaBasic: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func cremaParse(_ string: String) -> Date? {
        if let d = cremaFull.date(from: string) { return d }
        if let d = cremaBasic.date(from: string) { return d }
        return nil
    }
}

// MARK: - Homelab Coffee Bar

struct CoffeeBarDrink: Codable, Identifiable {
    var id: String
    var name: String
    var desc: String?
    var tag: String?
    var enabled: Bool?
}

struct CoffeeBarAdminSettings: Codable {
    var barTitle: String?
    var barSubtitle: String?
    var guestPin: String?
    var pinEnabled: Bool?
    var boardLocked: Bool?
    var showDialIn: Bool?
    var showRemaining: Bool?
    var allDrinks: [CoffeeBarDrink]?
    var milks: [String]?
}

struct CoffeeBarOrder: Codable, Identifiable {
    var id: Int
    var guestName: String?
    var beanName: String?
    var drinkName: String?
    var milk: String?
    var status: String?
}

struct CoffeeBarRating: Codable, Identifiable {
    var id: Int
    var guestName: String?
    var beanName: String?
    var rating: Int?
}

struct CoffeeBarState: Codable {
    var adminSettings: CoffeeBarAdminSettings?
    var orders: [CoffeeBarOrder]?
    var ratings: [CoffeeBarRating]?
}

struct CoffeeBarPostResponse: Codable {
    var ok: Bool?
    var state: CoffeeBarState?
}
