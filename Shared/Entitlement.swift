import Foundation

enum PremiumFeature: String, CaseIterable, Identifiable, Sendable {
    case scale, image, recipeFile, code, backup, history, statistics, report, theme, reminders

    var id: Self { self }
}

enum FreePlan {
    static let newRecipeLimit = 1
    static let legacyRecipeLimit = 5
    static var looseLimit: Bool?
    static var recipeLimit: Int { looseLimit == false ? newRecipeLimit : legacyRecipeLimit }
    static let pinnedLimit = 1
    static let historyDays = 7

    static func allowsRecipes(current: Int, adding: Int) -> Bool {
        adding == 0 || current + adding <= recipeLimit
    }
}

struct Entitlement: Codable, Equatable, Sendable {
    static let legacyTrialDays = 30
    static let lastLooseBuild = 307

    static func isLooseUser(originalAppVersion: String?) -> Bool? {
        guard let raw = originalAppVersion else { return nil }
        guard let build = Int(raw.trimmingCharacters(in: .whitespaces)) else { return true }
        return build <= lastLooseBuild
    }
    var firstOpen: Date
    var proStartedAt: Date?
    var trialClaimedAt: Date?
    var latestSeen: Date?
    var purchasedPro = false
    var expiryDisclosed = false
    var trialDays = 0
    var looseLimit: Bool?

    mutating func resolveLooseLimit(originalAppVersion: String?) {
        guard looseLimit == nil, let loose = Self.isLooseUser(originalAppVersion: originalAppVersion) else { return }
        looseLimit = loose
    }

    init(firstOpen: Date, proStartedAt: Date? = nil, trialDays: Int = 0) {
        self.firstOpen = firstOpen
        self.proStartedAt = proStartedAt
        self.trialDays = trialDays
    }

    private enum CodingKeys: String, CodingKey {
        case firstOpen, proStartedAt, trialClaimedAt, latestSeen, purchasedPro, expiryDisclosed, trialDays, looseLimit
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        firstOpen = try values.decode(Date.self, forKey: .firstOpen)
        proStartedAt = try values.decodeIfPresent(Date.self, forKey: .proStartedAt)
        trialClaimedAt = try values.decodeIfPresent(Date.self, forKey: .trialClaimedAt)
        latestSeen = try values.decodeIfPresent(Date.self, forKey: .latestSeen)
        purchasedPro = try values.decodeIfPresent(Bool.self, forKey: .purchasedPro) ?? false
        expiryDisclosed = try values.decodeIfPresent(Bool.self, forKey: .expiryDisclosed) ?? false
        trialDays = try values.decodeIfPresent(Int.self, forKey: .trialDays) ?? Self.legacyTrialDays
        looseLimit = try values.decodeIfPresent(Bool.self, forKey: .looseLimit)
    }

    var trialStart: Date { proStartedAt ?? firstOpen }
    var trialEnd: Date { trialStart.addingTimeInterval(Double(trialDays) * 86_400) }

    func remainingDays(at now: Date) -> Int {
        let seconds = trialEnd.timeIntervalSince(max(now, latestSeen ?? now))
        return Int(min(Double(max(0, trialDays)), max(0, ceil(seconds / 86_400))))
    }

    func hasPro(at now: Date, free: Bool = Launch.isFree) -> Bool {
        free || purchasedPro || (trialDays > 0 && now >= trialStart && remainingDays(at: now) > 0)
    }

    mutating func observe(_ now: Date, free: Bool) {
        if !free { proStartedAt = proStartedAt ?? now }
        latestSeen = max(now, latestSeen ?? now)
    }

    mutating func reconcile(purchased: Bool?, receiptDate: Date?) {
        if let purchased { purchasedPro = purchased }
        if let receiptDate {
            trialClaimedAt = min(trialClaimedAt ?? receiptDate, receiptDate)
            if trialDays == 0 { trialDays = Self.legacyTrialDays }
            proStartedAt = min(trialStart, receiptDate)
        }
    }
}

struct ReviewPolicy: Codable, Equatable {
    var useDays: Set<String> = []
    var lastRequest: Date?
    var pendingAfterCook = false
    var milestoneOffered = false

    mutating func recordUse(_ date: Date, calendar: Calendar = .current) {
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        if useDays.count < 3, let year = day.year, let month = day.month, let date = day.day {
            useDays.insert("\(year)-\(month)-\(date)")
        }
    }

    func canRequest(at now: Date, distinctCooked: Int, isQuiet: Bool) -> Bool {
        pendingAfterCook && isQuiet && useDays.count >= 3 && distinctCooked >= 3 &&
        (lastRequest.map { now.timeIntervalSince($0) >= 120 * 86_400 } ?? true)
    }
}
