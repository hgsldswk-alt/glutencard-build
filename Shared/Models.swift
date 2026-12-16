import Foundation

enum Strictness: String, Codable, CaseIterable { case strict, small }

enum CardStyle: String, Codable, CaseIterable, Identifiable {
    case clean, large, kids, business
    var id: String { rawValue }
}

struct Profile: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = ""
    var allergens: Set<Allergen> = [.gluten]
    var strictness: Strictness = .strict
    var style: CardStyle = .clean
    var extraPhrases: [String] = []
    var freeLine = ""
    var penLocation = ""
    var hideName = true

    var isCeliac: Bool { allergens.contains(.gluten) }
}

enum Answer: String, Codable, CaseIterable { case yes, no, unsure }

enum Outcome: String, Codable { case safe, sick, unknown }

struct MealOutcomes: Equatable {
    var fine = 0
    var unwell = 0
    var unsure = 0

    init(_ meals: [Meal]) {
        for meal in meals {
            switch meal.outcome {
            case .safe: fine += 1
            case .sick: unwell += 1
            case .unknown: unsure += 1
            }
        }
    }
}

struct Place: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var note = ""
    var favorite = false
    var created = Date()
}

struct Meal: Codable, Equatable, Identifiable {
    var id = UUID()
    var date = Date()
    var placeID: UUID?
    var dish = ""
    var answers: [String: Answer] = [:]
    var outcome: Outcome = .unknown
}

enum Symptom: String, Codable, CaseIterable, Identifiable {
    case bloating, pain, diarrhea, nausea, fatigue, headache, rash, brainfog
    var id: String { rawValue }
}

struct SymptomEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var date = Date()
    var symptoms: Set<Symptom> = []
    var note = ""
    var blamedMealID: UUID?
}

enum Checklist {
    static func allClear(_ answers: [String: Answer]) -> Bool {
        CardText.checklistIDs.allSatisfy { answers[$0] == .yes }
    }

    static func open(_ answers: [String: Answer]) -> [String] {
        CardText.checklistIDs.filter { answers[$0] != .yes }
    }
}

struct AppData: Codable, Equatable {
    var profiles: [Profile] = []
    var activeProfile: UUID?
    var cardLanguage: CardLanguage = .ja
    var freeLanguages: [CardLanguage] = [.en]
    var freeLanguageSwappedAt: Date?
    var places: [Place] = []
    var meals: [Meal] = []
    var symptoms: [SymptomEntry] = []
    var firstOpen = Date()

    static let freeRecordLimit = 4

    var profile: Profile? {
        profiles.first { $0.id == activeProfile } ?? profiles.first
    }

    var recordCount: Int { meals.count + symptoms.count }

    func meals(at place: UUID) -> [Meal] { meals.filter { $0.placeID == place }.sorted { $0.date > $1.date } }

    func place(_ id: UUID?) -> Place? { places.first { $0.id == id } }

    func safety(of place: UUID) -> Double? {
        let rated = meals(at: place).filter { $0.outcome != .unknown }
        guard !rated.isEmpty else { return nil }
        return Double(rated.filter { $0.outcome == .safe }.count) / Double(rated.count)
    }

    var rankedPlaces: [Place] {
        places.sorted { a, b in
            if a.favorite != b.favorite { return a.favorite }
            let sa = safety(of: a.id) ?? -1, sb = safety(of: b.id) ?? -1
            if sa != sb { return sa > sb }
            return a.created > b.created
        }
    }

    func monthStats(_ month: Date, calendar: Calendar = .current) -> (safeMeals: Int, sickDays: Int, safePlaces: Int) {
        let inMonth = { (d: Date) in calendar.isDate(d, equalTo: month, toGranularity: .month) }
        let ms = meals.filter { inMonth($0.date) }
        let sickDays = Set(symptoms.filter { inMonth($0.date) }.map { calendar.startOfDay(for: $0.date) }).count
        let safePlaces = Set(ms.filter { $0.outcome == .safe }.compactMap(\.placeID)).count
        return (ms.filter { $0.outcome == .safe }.count, sickDays, safePlaces)
    }

    func yearSafePlaces(_ year: Date, calendar: Calendar = .current) -> Int {
        Set(meals.filter { calendar.isDate($0.date, equalTo: year, toGranularity: .year) && $0.outcome == .safe }
            .compactMap(\.placeID)).count
    }
}

enum Detective {
    static let window: TimeInterval = 72 * 3600

    struct Suspect: Equatable {
        var placeID: UUID?
        var dish: String
        var hits: Int
        var lastMeal: UUID
    }

    static func candidates(for entry: SymptomEntry, meals: [Meal]) -> [Meal] {
        meals.filter { $0.date <= entry.date && entry.date.timeIntervalSince($0.date) <= window }
            .sorted { $0.date > $1.date }
    }

    static func rank(symptoms: [SymptomEntry], meals: [Meal]) -> [Suspect] {
        guard let newest = symptoms.max(by: { $0.date < $1.date }) else { return [] }
        let current = candidates(for: newest, meals: meals)
        func key(_ m: Meal) -> String {
            if let p = m.placeID { return "p:" + p.uuidString }
            return "d:" + m.dish.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        var result: [String: Suspect] = [:]
        for meal in current {
            let k = key(meal)
            guard result[k] == nil else { continue }
            let hits = symptoms.filter { entry in candidates(for: entry, meals: meals).contains { key($0) == k } }.count
            result[k] = Suspect(placeID: meal.placeID, dish: meal.dish, hits: hits, lastMeal: meal.id)
        }
        return result.values.sorted { a, b in
            if a.hits != b.hits { return a.hits > b.hits }
            return a.dish < b.dish
        }
    }

    static func enoughData(_ symptoms: [SymptomEntry]) -> Bool { symptoms.count >= 2 }
}

enum ShareCode {
    static let prefix = "GLUTENCARD1:"

    struct Payload: Codable, Equatable {
        var a: [String]
        var s: String
        var p: [String]
        var f: String
    }

    static func encode(_ profile: Profile) -> String {
        let payload = Payload(a: profile.allergens.map(\.rawValue).sorted(), s: profile.strictness.rawValue,
                              p: profile.extraPhrases.filter { CardText.libraryIDs.contains($0) }, f: "")
        let data = (try? JSONEncoder().encode(payload)) ?? Data()
        return prefix + data.base64EncodedString()
    }

    static func decode(_ text: String) -> Profile? {
        guard let range = text.range(of: prefix) else { return nil }
        let body = text[range.upperBound...].prefix { !$0.isWhitespace }
        guard let data = Data(base64Encoded: String(body)),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else { return nil }
        var profile = Profile()
        profile.allergens = Set(payload.a.compactMap(Allergen.init(rawValue:)))
        if profile.allergens.isEmpty { return nil }
        profile.strictness = Strictness(rawValue: payload.s) ?? .strict
        profile.extraPhrases = payload.p.filter { CardText.libraryIDs.contains($0) }
        profile.freeLine = String(payload.f.prefix(140))
        return profile
    }
}

enum DinerScene: String, CaseIterable, Identifiable {
    case delivery, hotel, school
    var id: String { rawValue }
    var phrases: [String] {
        switch self {
        case .delivery: ["x.board", "x.sauce", "x.croutons", "x.notsure"]
        case .hotel: ["x.toaster", "x.board", "x.gloves", "x.thanks"]
        case .school: ["x.kid", "x.board", "x.gloves", "x.notsure"]
        }
    }
}
