import Foundation

@MainActor
final class Store: ObservableObject {
    @Published var data: AppData { didSet { scheduleSave() } }

    private let url: URL
    private let queue = DispatchQueue(label: "glutencard.save", qos: .utility)

    init(url: URL? = nil, initial: AppData? = nil) {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.url = url ?? dir.appendingPathComponent("glutencard.json")
        if let initial {
            data = initial
        } else if Launch.reset {
            data = Launch.seed ? Seed.make() : AppData()
            if Launch.uiTesting && Launch.has("-full-log") {
                while data.recordCount < AppData.freeRecordLimit { data.meals.append(Meal()) }
            }
        } else if let raw = try? Data(contentsOf: self.url), let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = decoded
        } else {
            data = AppData()
        }
    }

    private func scheduleSave() {
        let snapshot = data, target = url
        queue.async {
            try? FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let raw = try? JSONEncoder().encode(snapshot) { try? raw.write(to: target, options: .atomic) }
        }
    }

    func flush() { queue.sync {} }


    var profile: Profile? { data.profile }

    func saveProfile(_ p: Profile) {
        if let i = data.profiles.firstIndex(where: { $0.id == p.id }) { data.profiles[i] = p } else { data.profiles.append(p) }
        if data.activeProfile == nil { data.activeProfile = p.id }
    }

    @discardableResult
    func addPlace(_ name: String) -> Place {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existing = data.places.first(where: { $0.name.caseInsensitiveCompare(clean) == .orderedSame }) { return existing }
        let place = Place(name: clean)
        data.places.append(place)
        return place
    }

    func toggleFavorite(_ id: UUID) {
        guard let i = data.places.firstIndex(where: { $0.id == id }) else { return }
        data.places[i].favorite.toggle()
    }

    func deletePlace(_ id: UUID) {
        data.places.removeAll { $0.id == id }
        for i in data.meals.indices where data.meals[i].placeID == id { data.meals[i].placeID = nil }
    }

    func saveMeal(_ meal: Meal) {
        if let i = data.meals.firstIndex(where: { $0.id == meal.id }) { data.meals[i] = meal } else { data.meals.append(meal) }
    }

    func deleteMeal(_ id: UUID) { data.meals.removeAll { $0.id == id } }

    func addSymptom(_ entry: SymptomEntry) { data.symptoms.append(entry) }

    func deleteSymptom(_ id: UUID) { data.symptoms.removeAll { $0.id == id } }

    func blame(meal: UUID, symptom: UUID) {
        if let i = data.meals.firstIndex(where: { $0.id == meal }) { data.meals[i].outcome = .sick }
        if let j = data.symptoms.firstIndex(where: { $0.id == symptom }) { data.symptoms[j].blamedMealID = meal }
    }

    @discardableResult
    func setLanguage(_ lang: CardLanguage, pro: Bool) -> Bool {
        guard Gate.canUse(lang, data: data, pro: pro) else { return false }
        data.cardLanguage = lang
        return true
    }

    @discardableResult
    func claimFreeLanguage(_ lang: CardLanguage) -> Bool {
        guard Gate.canAddFreeLanguage(data), !data.freeLanguages.contains(lang) else { return false }
        data.freeLanguages.append(lang)
        data.cardLanguage = lang
        return true
    }

    @discardableResult
    func swapFreeLanguage(to lang: CardLanguage, now: Date = Date()) -> Bool {
        guard !data.freeLanguages.contains(lang), Gate.canSwapFreeLanguage(data, now: now), let i = data.freeLanguages.firstIndex(where: { $0 != .en }) else { return false }
        data.freeLanguages[i] = lang
        data.freeLanguageSwappedAt = now
        data.cardLanguage = lang
        return true
    }

    @Published var showSettings = false
    @Published private(set) var pendingImport: CardImportDraft?

    @discardableResult
    func prepareImport(_ text: String, pasted: Bool = false) -> Bool {
        guard pendingImport == nil, let card = ShareCode.decode(text) else { return false }
        let match = data.profiles.first { saved in
            var copy = card
            copy.id = saved.id
            return copy == saved
        }
        pendingImport = CardImportDraft(profile: match ?? card, existing: match != nil,
                                        inSettings: showSettings, pasted: pasted)
        return true
    }

    func cancelImport() { pendingImport = nil }

    @discardableResult
    func confirmImport(_ id: UUID) -> Bool {
        guard let draft = pendingImport, draft.id == id else { return false }
        pendingImport = nil
        if draft.existing {
            guard data.profiles.contains(draft.profile) else { return false }
        } else {
            saveProfile(draft.profile)
        }
        data.activeProfile = draft.profile.id
        return true
    }
}

struct CardImportDraft: Identifiable {
    let id = UUID()
    let profile: Profile
    let existing: Bool
    let inSettings: Bool
    let pasted: Bool
}

enum Seed {
    static func make(now: Date = Date()) -> AppData {
        var d = AppData()
        var p = Profile()
        p.name = "Mia"
        p.allergens = [.gluten, .sesame]
        p.extraPhrases = ["x.soy", "x.fryer"]
        p.penLocation = "Front pocket of my bag"
        d.profiles = [p]
        d.activeProfile = p.id
        d.cardLanguage = .ja
        d.freeLanguages = [.en, .ja]
        let names = ["Sakura Sushi", "Trattoria Luna", "Green Bowl Cafe", "Noodle House 88"]
        d.places = names.enumerated().map { i, n in
            var place = Place(name: n)
            place.favorite = i == 0
            place.created = now.addingTimeInterval(Double(-i) * 86400 * 20)
            return place
        }
        func meal(_ place: Int, _ dish: String, _ daysAgo: Double, _ outcome: Outcome) -> Meal {
            var m = Meal(date: now.addingTimeInterval(-daysAgo * 86400), placeID: d.places[place].id, dish: dish, outcome: outcome)
            m.answers = Dictionary(uniqueKeysWithValues: CardText.checklistIDs.map { ($0, outcome == .sick ? Answer.unsure : .yes) })
            return m
        }
        d.meals = [
            meal(0, "Salmon nigiri, tamari", 1.2, .safe),
            meal(1, "Risotto ai funghi", 3.5, .safe),
            meal(3, "Fried rice", 2.1, .unknown),
            meal(3, "Pad thai", 12.2, .sick),
            meal(2, "Quinoa bowl", 6, .safe),
            meal(0, "Chirashi", 9, .safe),
        ]
        d.symptoms = [
            SymptomEntry(date: now.addingTimeInterval(-1.5 * 86400), symptoms: [.bloating, .pain]),
            SymptomEntry(date: now.addingTimeInterval(-11.5 * 86400), symptoms: [.pain, .fatigue]),
        ]
        return d
    }
}
