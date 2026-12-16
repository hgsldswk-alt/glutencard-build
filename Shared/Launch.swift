import Foundation

enum Launch {
    static let freePeriod = false

    static var arguments: [String] { ProcessInfo.processInfo.arguments }
    static func has(_ flag: String) -> Bool { arguments.contains(flag) }

    static var uiTesting: Bool {
        #if DEBUG
        return has("-ui-testing")
        #else
        return false
        #endif
    }
    static var seed: Bool { uiTesting && has("-seed") }
    static var reset: Bool { uiTesting && has("-reset") }
    static var proForTests: Bool { uiTesting && has("-pro") }
    static var screenshots: Bool { seed && has("-store-shots") }
}

private final class BundleToken {}

enum L {
    static let bundle = Bundle(for: BundleToken.self)
    static func t(_ key: String) -> String { NSLocalizedString(key, bundle: bundle, comment: "") }
    static func f(_ key: String, _ values: CVarArg...) -> String {
        String(format: t(key), locale: Locale.current, arguments: values)
    }
}

struct Entitlement: Equatable {
    var purchasedPro = false
    var hasPro: Bool { Launch.freePeriod || Launch.proForTests || purchasedPro }
}

enum Gate {
    static func canUse(_ lang: CardLanguage, data: AppData, pro: Bool) -> Bool {
        pro || data.freeLanguages.contains(lang)
    }

    static func canAddFreeLanguage(_ data: AppData) -> Bool { data.freeLanguages.count < CardLanguage.freeCount }
    static let freeSwapDays = 30
    static func canSwapFreeLanguage(_ data: AppData, now: Date = Date()) -> Bool {
        guard !canAddFreeLanguage(data), data.freeLanguages.contains(where: { $0 != .en }) else { return false }
        guard let last = data.freeLanguageSwappedAt else { return true }
        return now.timeIntervalSince(last) >= TimeInterval(freeSwapDays * 86400)
    }

    static func canAddRecord(_ data: AppData, pro: Bool) -> Bool {
        pro || data.recordCount < AppData.freeRecordLimit
    }
}
