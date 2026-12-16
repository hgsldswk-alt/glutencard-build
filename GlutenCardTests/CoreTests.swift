import Foundation
import SwiftUI
import XCTest
@testable import GlutenCard

final class CoreTests: XCTestCase {
    func testEveryPhraseHasAllEightLanguages() {
        for (id, row) in CardText.table {
            for lang in CardLanguage.allCases {
                let text = row[lang] ?? ""
                XCTAssertFalse(text.trimmingCharacters(in: .whitespaces).isEmpty, "\(id) missing \(lang)")
            }
        }
        for a in Allergen.allCases { XCTAssertTrue(CardText.has(a.key), a.key) }
        for id in CardText.checklistIDs + CardText.libraryIDs + CardText.kitchenIDs { XCTAssertTrue(CardText.has(id), id) }
        for scene in DinerScene.allCases { for id in scene.phrases { XCTAssertTrue(CardText.libraryIDs.contains(id), id) } }
    }

    func testNonEnglishCardsAreActuallyTranslated() {
        for id in ["card.celiac.title", "card.celiac.body", "e.title", "e.call", "q.fryer"] {
            let en = CardText.text(id, .en)
            for lang in CardLanguage.allCases where lang != .en {
                XCTAssertNotEqual(CardText.text(id, lang), en, "\(id) \(lang) is still English")
            }
        }
    }

    func testChecklistYesIsSafe() {
        var answers: [String: Answer] = [:]
        XCTAssertFalse(Checklist.allClear(answers))
        XCTAssertEqual(Checklist.open(answers).count, 6)
        for q in CardText.checklistIDs { answers[q] = .yes }
        XCTAssertTrue(Checklist.allClear(answers))
        answers["q.fryer"] = .unsure
        answers["q.sauce"] = .no
        XCTAssertEqual(Checklist.open(answers), ["q.fryer", "q.sauce"])
    }

    func testChecklistDoesNotAssertAMealResultAndUnknownStaysVisible() {
        let answers = Dictionary(uniqueKeysWithValues: CardText.checklistIDs.map { ($0, Answer.yes) })
        XCTAssertTrue(Checklist.allClear(answers))
        let pending = Meal(answers: answers)
        XCTAssertEqual(pending.outcome, .unknown)
        let counts = MealOutcomes([pending, Meal(outcome: .safe), Meal(outcome: .sick), Meal(outcome: .unknown)])
        XCTAssertEqual(counts.fine, 1)
        XCTAssertEqual(counts.unwell, 1)
        XCTAssertEqual(counts.unsure, 2)
        XCTAssertEqual(MealOutcomes([]).fine, 0)
    }

    func testPlaceShareIncludesContextButOmitsPrivateDetails() {
        var d = AppData()
        let place = Place(name: "Cafe", note: "private-note")
        d.places = [place]
        d.meals = [
            Meal(placeID: place.id, dish: "Rice", outcome: .safe),
            Meal(placeID: place.id, dish: "private-dish", outcome: .sick),
            Meal(placeID: place.id, dish: "pending-dish", outcome: .unknown)
        ]
        let text = PlaceShare.text(place: place, data: d)
        XCTAssertTrue(text.contains("Cafe"))
        XCTAssertTrue(text.contains("Rice"))
        XCTAssertTrue(text.contains(L.t("places.notice")))
        XCTAssertFalse(text.contains("private-"))
        XCTAssertFalse(text.contains("pending-"))
        XCTAssertFalse(text.contains("100%"))
        XCTAssertFalse(text.contains("Safe for me"))
        d.meals.removeAll()
        XCTAssertTrue(PlaceShare.text(place: place, data: d).contains(L.t("places.notice")))
    }

    func testSafetyScoreAndRanking() {
        var d = AppData()
        let a = Place(name: "A"), b = Place(name: "B")
        var c = Place(name: "C"); c.favorite = true
        d.places = [a, b, c]
        d.meals = [
            Meal(placeID: a.id, outcome: .safe), Meal(placeID: a.id, outcome: .sick),
            Meal(placeID: b.id, outcome: .safe), Meal(placeID: b.id, outcome: .unknown),
        ]
        XCTAssertEqual(d.safety(of: a.id), 0.5)
        XCTAssertEqual(d.safety(of: b.id), 1.0)
        XCTAssertNil(d.safety(of: c.id))
        XCTAssertEqual(d.rankedPlaces.map(\.name), ["C", "B", "A"])
    }

    func testDetectiveRanksRepeatSuspectFirst() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let noodle = UUID(), sushi = UUID()
        let meals = [
            Meal(date: now.addingTimeInterval(-20 * 3600), placeID: sushi, dish: "Sushi"),
            Meal(date: now.addingTimeInterval(-30 * 3600), placeID: noodle, dish: "Pad thai"),
            Meal(date: now.addingTimeInterval(-10 * 86400 - 5 * 3600), placeID: noodle, dish: "Fried rice"),
            Meal(date: now.addingTimeInterval(-5 * 86400), placeID: sushi, dish: "Chirashi"), // not before any symptom window
        ]
        let symptoms = [
            SymptomEntry(date: now, symptoms: [.pain]),
            SymptomEntry(date: now.addingTimeInterval(-10 * 86400), symptoms: [.bloating]),
        ]
        let ranked = Detective.rank(symptoms: symptoms, meals: meals)
        XCTAssertEqual(ranked.first?.placeID, noodle)
        XCTAssertEqual(ranked.first?.hits, 2)
        XCTAssertEqual(ranked.last?.placeID, sushi)
        XCTAssertEqual(ranked.last?.hits, 1)
        XCTAssertTrue(Detective.enoughData(symptoms))
        XCTAssertFalse(Detective.enoughData(Array(symptoms.prefix(1))))
    }

    func testDetectiveIgnoresMealsAfterSymptomsAndOutsideWindow() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let meals = [
            Meal(date: now.addingTimeInterval(3600), dish: "Later"),
            Meal(date: now.addingTimeInterval(-73 * 3600), dish: "Too early"),
            Meal(date: now.addingTimeInterval(-71 * 3600), dish: "Inside"),
        ]
        let ranked = Detective.rank(symptoms: [SymptomEntry(date: now)], meals: meals)
        XCTAssertEqual(ranked.map(\.dish), ["Inside"])
    }

    func testShareCodeRoundTripAndJunk() {
        var p = Profile()
        p.allergens = [.gluten, .sesame]
        p.strictness = .small
        p.extraPhrases = ["x.soy", "x.kid"]
        p.freeLine = "No miso please"
        p.name = "Secret name"
        let code = ShareCode.encode(p)
        XCTAssertFalse(code.contains("Secret"))
        let back = ShareCode.decode("Look: " + code + " thanks")
        XCTAssertEqual(back?.allergens, p.allergens)
        XCTAssertEqual(back?.strictness, .small)
        XCTAssertEqual(back?.extraPhrases, ["x.soy", "x.kid"])
        XCTAssertEqual(back?.freeLine, "")
        XCTAssertEqual(p.freeLine, "No miso please")
        let raw = Data(base64Encoded: String(code.dropFirst(ShareCode.prefix.count)))
        XCTAssertNotNil(raw)
        let json = String(decoding: raw ?? Data(), as: UTF8.self)
        XCTAssertFalse(json.contains("No miso please"))
        XCTAssertFalse(json.contains("Secret name"))
        XCTAssertEqual(back?.name, "")
        XCTAssertNil(ShareCode.decode("hello"))
        XCTAssertNil(ShareCode.decode(ShareCode.prefix + "!!!"))
    }

    func testShareCodeDropsUnknownPhrases() throws {
        let payload = ShareCode.Payload(a: ["gluten", "bogus"], s: "strict", p: ["x.soy", "evil"], f: String(repeating: "a", count: 500))
        let code = ShareCode.prefix + (try JSONEncoder().encode(payload)).base64EncodedString()
        let p = try XCTUnwrap(ShareCode.decode(code))
        XCTAssertEqual(p.allergens, [.gluten])
        XCTAssertEqual(p.extraPhrases, ["x.soy"])
        XCTAssertEqual(p.freeLine.count, 140)
    }

    @MainActor
    func testLegacyImportPreviewsNotesAndCancelPreservesActiveCard() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        let original = Seed.make()
        let store = Store(url: url, initial: original)
        defer {
            store.flush()
            try? FileManager.default.removeItem(at: url)
        }
        let payload = ShareCode.Payload(a: ["sesame"], s: "strict", p: ["x.soy"], f: "Legacy note")
        let code = ShareCode.prefix + (try JSONEncoder().encode(payload)).base64EncodedString()
        store.showSettings = true
        XCTAssertTrue(store.prepareImport("glutencard://import?code=" + code))
        let preview = try XCTUnwrap(store.pendingImport)
        XCTAssertTrue(preview.inSettings)
        XCTAssertFalse(preview.pasted)
        XCTAssertEqual(preview.profile.freeLine, "Legacy note")
        XCTAssertEqual(preview.profile.extraPhrases, ["x.soy"])
        XCTAssertFalse(store.prepareImport(ShareCode.encode(Profile()), pasted: true))
        XCTAssertEqual(store.data, original)
        let sheet = store.importBinding(inSettings: true)
        XCTAssertNil(store.importBinding(inSettings: false).wrappedValue)
        sheet.wrappedValue = nil
        XCTAssertNil(store.pendingImport)
        XCTAssertFalse(store.confirmImport(preview.id))
        XCTAssertEqual(store.data, original)
        XCTAssertTrue(store.prepareImport(code, pasted: true))
        let reviewed = try XCTUnwrap(store.pendingImport)
        XCTAssertEqual(reviewed.profile.freeLine, "Legacy note")
        XCTAssertFalse(store.confirmImport(preview.id))
        XCTAssertTrue(store.confirmImport(reviewed.id))
        XCTAssertFalse(store.confirmImport(reviewed.id))
        XCTAssertEqual(store.profile, reviewed.profile)
        XCTAssertEqual(store.data.profiles, original.profiles + [reviewed.profile])
        XCTAssertEqual(store.data.activeProfile, reviewed.profile.id)
        store.showSettings = false
        XCTAssertTrue(store.prepareImport(code))
        let again = try XCTUnwrap(store.pendingImport)
        XCTAssertTrue(again.existing)
        XCTAssertFalse(again.inSettings)
        XCTAssertEqual(again.profile, reviewed.profile)
        XCTAssertTrue(store.confirmImport(again.id))
        XCTAssertEqual(store.data.profiles.count, original.profiles.count + 1)
        XCTAssertTrue(store.prepareImport(code))
        store.cancelImport()
        XCTAssertNil(store.pendingImport)
        store.flush()
        let saved = try JSONDecoder().decode(AppData.self, from: Data(contentsOf: url))
        XCTAssertEqual(saved.profiles, store.data.profiles)
        XCTAssertEqual(saved.activeProfile, reviewed.profile.id)
    }

    func testFreeTierGates() {
        var d = AppData()
        XCTAssertTrue(Gate.canUse(.en, data: d, pro: false))
        XCTAssertFalse(Gate.canUse(.ja, data: d, pro: false))
        XCTAssertTrue(Gate.canAddFreeLanguage(d))
        d.freeLanguages.append(.ja)
        XCTAssertFalse(Gate.canAddFreeLanguage(d))
        XCTAssertTrue(Gate.canUse(.ko, data: d, pro: true))
        d.meals = Array(repeating: Meal(), count: AppData.freeRecordLimit - 1)
        XCTAssertTrue(Gate.canAddRecord(d, pro: false))
        d.symptoms = [SymptomEntry()]
        XCTAssertFalse(Gate.canAddRecord(d, pro: false))
        XCTAssertTrue(Gate.canAddRecord(d, pro: true))
    }

    @MainActor
    func testWrongFreeLanguageCanBeChangedBack() {
        let store = Store(url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), initial: AppData())
        let day0 = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertTrue(store.claimFreeLanguage(.ko))
        XCTAssertTrue(Gate.canSwapFreeLanguage(store.data, now: day0))
        XCTAssertFalse(store.swapFreeLanguage(to: .en, now: day0), "English is already free")
        XCTAssertFalse(store.swapFreeLanguage(to: .ko, now: day0), "same language")
        XCTAssertNil(store.data.freeLanguageSwappedAt, "failed swaps don't use up the 30 days")
        XCTAssertTrue(store.swapFreeLanguage(to: .ja, now: day0))
        XCTAssertEqual(store.data.freeLanguages, [.en, .ja])
        XCTAssertEqual(store.data.cardLanguage, .ja)
        XCTAssertFalse(store.swapFreeLanguage(to: .ko, now: day0.addingTimeInterval(29 * 86400)), "once per 30 days")
        XCTAssertTrue(store.swapFreeLanguage(to: .ko, now: day0.addingTimeInterval(30 * 86400)))
    }

    @MainActor
    func testStoreLanguageUnlockAndImport() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        let store = Store(url: url, initial: AppData())
        XCTAssertFalse(store.setLanguage(.ja, pro: false), "tapping alone never claims the free slot")
        XCTAssertEqual(store.data.freeLanguages, [.en])
        XCTAssertTrue(store.claimFreeLanguage(.ja))
        XCTAssertEqual(store.data.freeLanguages, [.en, .ja])
        XCTAssertFalse(store.claimFreeLanguage(.ko))
        XCTAssertFalse(store.setLanguage(.ko, pro: false))
        XCTAssertEqual(store.data.cardLanguage, .ja)
        XCTAssertTrue(store.setLanguage(.ko, pro: true))

        var p = Profile(); p.allergens = [.peanuts]
        XCTAssertTrue(store.prepareImport(ShareCode.encode(p)))
        let draft = try XCTUnwrap(store.pendingImport)
        XCTAssertTrue(store.confirmImport(draft.id))
        XCTAssertEqual(store.profile?.allergens, [.peanuts])
        XCTAssertFalse(store.prepareImport("nope"))

        let place = store.addPlace("  Luna ")
        XCTAssertEqual(store.addPlace("luna").id, place.id)
        store.flush()
        let reloaded = Store(url: url)
        XCTAssertEqual(reloaded.data.places.count, 1)
    }

    @MainActor
    func testBlameMarksMealSick() {
        let store = Store(url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), initial: AppData())
        let meal = Meal(dish: "Ramen")
        store.saveMeal(meal)
        let s = SymptomEntry()
        store.addSymptom(s)
        store.blame(meal: meal.id, symptom: s.id)
        XCTAssertEqual(store.data.meals.first?.outcome, .sick)
        XCTAssertEqual(store.data.symptoms.first?.blamedMealID, meal.id)
    }

    func testMilestoneShowsActualCountAndDismissesOnlyItsThreshold() throws {
        var data = AppData()
        XCTAssertNil(Milestone.card(for: data, seen: 0))
        var seen = 0
        for n in 1...6 {
            let place = Place(name: "Place \(n)")
            data.places.append(place)
            data.meals.append(Meal(placeID: place.id, outcome: .safe))
            data.meals.append(Meal(placeID: place.id, outcome: .safe))
            data.meals.append(Meal(placeID: nil, outcome: .safe))
            if n == 3 || n == 6 {
                let card = try XCTUnwrap(Milestone.card(for: data, seen: seen))
                XCTAssertEqual(card.threshold, n == 3 ? 1 : 5)
                XCTAssertEqual(card.count, n)
                XCTAssertEqual(card.title, L.f("milestone.title %lld", n))
                XCTAssertEqual(card.share.components(separatedBy: "\n").first, L.f("milestone.share %lld", n))
                seen = card.threshold
                XCTAssertNil(Milestone.card(for: data, seen: seen))
            }
        }
    }

    func testYearShareCountsEntriesOnlyWhenEnabled() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 9 * 3600))
        let start = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 1, day: 1)))
        var data = AppData()
        let p = Place(name: "Cafe")
        data.places = [p]
        data.meals = [Meal(date: start, placeID: p.id, outcome: .safe)]
        data.symptoms = [-1, 0, 3600].map { SymptomEntry(date: start.addingTimeInterval(TimeInterval($0))) }
        XCTAssertEqual(data.monthStats(start, calendar: cal).sickDays, 1)
        let title = L.f("report.year %lld", 1)
        let footer = "— " + L.t("share.footer")
        for enabled in [false, true, false] {
            let recap = YearRecap(data: data, year: start, includeSymptoms: enabled, calendar: cal)
            XCTAssertEqual(recap.title, title)
            let expected = enabled ? [title, L.f("report.year.sick %lld", 2), footer] : [title, footer]
            XCTAssertEqual(recap.shareText, expected.joined(separator: "\n"))
        }
    }

    func testMonthAndYearStats() {
        let cal = Calendar(identifier: .gregorian)
        let now = Date()
        var d = AppData()
        let p = Place(name: "P")
        d.places = [p]
        d.meals = [Meal(date: now, placeID: p.id, outcome: .safe), Meal(date: now, placeID: p.id, outcome: .safe),
                   Meal(date: now, placeID: nil, outcome: .sick)]
        d.symptoms = [SymptomEntry(date: now), SymptomEntry(date: now)]
        let s = d.monthStats(now, calendar: cal)
        XCTAssertEqual(s.safeMeals, 2)
        XCTAssertEqual(s.safePlaces, 1)
        XCTAssertEqual(s.sickDays, 1)
        XCTAssertEqual(d.yearSafePlaces(now, calendar: cal), 1)
    }

    func testIngredientsSearchAndNoSafeVerdict() {
        XCTAssertGreaterThan(Ingredients.all.count, 100)
        XCTAssertEqual(Set(Ingredients.all.map(\.name)).count, Ingredients.all.count, "duplicate names")
        XCTAssertEqual(Ingredients.search("醤油").first?.verdict, .contains)
        XCTAssertEqual(Ingredients.search("quinoa").first?.verdict, .free)
        XCTAssertEqual(Ingredients.search("oats").first?.verdict, .check)
        XCTAssertEqual(Ingredients.search("").count, Ingredients.all.count)
    }

    func testSeedIsConsistent() {
        let d = Seed.make()
        XCTAssertNotNil(d.profile)
        XCTAssertTrue(d.meals.allSatisfy { $0.placeID == nil || d.place($0.placeID) != nil })
        XCTAssertFalse(Detective.rank(symptoms: d.symptoms, meals: d.meals).isEmpty)
    }

    func testUILocalizationKeysExist() {
        for key in ["tab.card", "checklist.title", "detective.title", "paywall.title", "onboard.title", "share.footer"] {
            XCTAssertNotEqual(L.t(key), key, key)
        }
    }
}
