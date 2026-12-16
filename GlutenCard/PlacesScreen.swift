import SwiftUI

struct PlacesScreen: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Binding var showPaywall: Bool
    @State private var newMeal: Meal?

    var body: some View {
        NavigationStack {
            Group {
                if store.data.places.isEmpty {
                    StateBanner(art: "emptyPlaces", symbol: "fork.knife.circle", text: L.t("places.empty"), tint: .brand,
                                button: L.t("places.add"), buttonID: "places.add.empty") { if Gate.canAddRecord(store.data, pro: purchases.hasPro) { newMeal = Meal() } else { showPaywall = true } }
                        .frame(maxHeight: .infinity)
                } else {
                    List {
                        Text(L.t("places.notice"))
                            .font(.footnote).foregroundStyle(.secondary)
                            .listRowBackground(Color.clear).accessibilityIdentifier("places.notice")
                        MilestoneBanner().listRowBackground(Color.clear)
                        ForEach(store.data.rankedPlaces) { place in
                            NavigationLink(value: place.id) { PlaceRow(place: place) }
                                .accessibilityIdentifier("place.\(place.name)")
                                .swipeActions {
                                    Button(role: .destructive) { store.deletePlace(place.id) } label: { Label(L.t("common.delete"), systemImage: "trash") }
                                    Button { store.toggleFavorite(place.id) } label: { Label(L.t("places.favorite"), systemImage: "star") }.tint(.amber)
                                }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(L.t("tab.places"))
            .navigationDestination(for: UUID.self) { id in PlaceDetail(placeID: id, showPaywall: $showPaywall) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { if Gate.canAddRecord(store.data, pro: purchases.hasPro) { newMeal = Meal() } else { showPaywall = true } } label: { Image(systemName: "plus.circle.fill") }
                        .accessibilityIdentifier("places.add")
                }
            }
            .sheet(item: $newMeal) { m in MealEditor(meal: m, showPaywall: $showPaywall) }
        }
    }
}

struct OutcomeSummary: View {
    let meals: [Meal]
    @EnvironmentObject var purchases: Purchases

    var body: some View {
        let counts = MealOutcomes(meals)
        VStack(alignment: .trailing, spacing: 2) {
            if meals.isEmpty {
                Text(L.t("places.unrated"))
            } else if purchases.hasPro {
                Text(L.f("places.outcomes %lld %lld", counts.fine, counts.unwell))
                if counts.unsure > 0 { Text(L.f("places.pending %lld", counts.unsure)) }
            } else {
                Image(systemName: "lock.fill").accessibilityLabel(Text(L.t("paywall.score")))
            }
        }
        .font(.caption.weight(.semibold).monospacedDigit())
        .multilineTextAlignment(.trailing)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }
}

struct PlaceRow: View {
    @EnvironmentObject var store: Store
    var place: Place
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: place.favorite ? "star.circle.fill" : "fork.knife.circle")
                .font(.title2).foregroundStyle(place.favorite ? Color.amber : Color.brand)
            VStack(alignment: .leading, spacing: 2) {
                Text(place.name).font(.body.weight(.semibold))
                Text(L.f("places.meals %lld", store.data.meals(at: place.id).count)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            OutcomeSummary(meals: store.data.meals(at: place.id))
        }
    }
}

struct PlaceDetail: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    var placeID: UUID
    @Binding var showPaywall: Bool
    @State private var newMeal: Meal?

    var body: some View {
        let place = store.data.place(placeID)
        List {
            if let place {
                Section {
                    HStack {
                        Text(L.t("places.score")).font(.headline)
                        Spacer()
                        OutcomeSummary(meals: store.data.meals(at: place.id))
                    }
                    Text(L.t("places.notice")).font(.footnote).foregroundStyle(.secondary)
                    ShareButton(items: [PlaceShare.text(place: place, data: store.data)], label: L.t("places.share"), id: "place.share")
                }
                Section(L.t("places.history")) {
                    ForEach(store.data.meals(at: place.id)) { meal in
                        Button { newMeal = meal } label: { MealRow(meal: meal, showPlace: false) }
                            .buttonStyle(.plain)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.cream.ignoresSafeArea())
        .navigationTitle(place?.name ?? "")
        .toolbar {
            Button { if Gate.canAddRecord(store.data, pro: purchases.hasPro) { newMeal = Meal(placeID: placeID) } else { showPaywall = true } } label: { Image(systemName: "plus") }
                .accessibilityIdentifier("place.addMeal")
        }
        .sheet(item: $newMeal) { m in MealEditor(meal: m, showPaywall: $showPaywall) }
    }
}

enum PlaceShare {
    static func text(place: Place, data: AppData) -> String {
        let safe = data.meals(at: place.id).filter { $0.outcome == .safe }
        var lines = [L.f("share.place.title %@", place.name)]
        lines += safe.prefix(5).filter { !$0.dish.isEmpty }.map { "• " + $0.dish }
        lines.append(L.t("places.notice"))
        lines.append("— " + L.t("share.footer"))
        return lines.joined(separator: "\n")
    }
}

struct MealRow: View {
    @EnvironmentObject var store: Store
    var meal: Meal
    var showPlace = true

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: meal.outcome == .safe ? "checkmark.circle.fill" : (meal.outcome == .sick ? "exclamationmark.octagon.fill" : "circle.dashed"))
                .foregroundStyle(meal.outcome == .safe ? Color.brand : (meal.outcome == .sick ? Color.danger : Color.secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text(meal.dish.isEmpty ? L.t("meal.untitled") : meal.dish).font(.body)
                HStack(spacing: 6) {
                    if showPlace, let p = store.data.place(meal.placeID) { Text(p.name) }
                    Text(meal.date.short)
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !meal.answers.isEmpty {
                let open = Checklist.open(meal.answers).count
                Text(open == 0 ? "6/6" : "\(6 - open)/6").font(.caption.monospacedDigit())
                    .foregroundStyle(open == 0 ? Color.brand : Color.amber)
            }
        }
        .contentShape(Rectangle())
    }
}

struct MealEditor: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss
    @State var meal: Meal
    @Binding var showPaywall: Bool
    var onSaved: () -> Void = {}
    @State private var placeName = ""
    @State private var limitPaywall = false

    private var isNew: Bool { !store.data.meals.contains { $0.id == meal.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section(L.t("meal.place")) {
                    TextField(L.t("meal.place.placeholder"), text: $placeName)
                        .accessibilityIdentifier("meal.place")
                    if placeName.isEmpty, !store.data.places.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(store.data.rankedPlaces.prefix(8)) { p in
                                    Button(p.name) { placeName = p.name }.buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                    Text(L.t("meal.offline")).font(.caption).foregroundStyle(.secondary)
                }
                Section(L.t("meal.dish")) {
                    TextField(L.t("meal.dish.placeholder"), text: $meal.dish).accessibilityIdentifier("meal.dish")
                    DatePicker(L.t("meal.date"), selection: $meal.date)
                }
                Section(L.t("meal.outcome")) {
                    Picker(L.t("meal.outcome"), selection: $meal.outcome) {
                        Text(L.t("outcome.safe")).tag(Outcome.safe)
                        Text(L.t("outcome.unknown")).tag(Outcome.unknown)
                        Text(L.t("outcome.sick")).tag(Outcome.sick)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("meal.outcome")
                }
                if !meal.answers.isEmpty {
                    Section(L.t("checklist.title")) {
                        ForEach(CardText.checklistIDs, id: \.self) { q in
                            let a = meal.answers[q]
                            HStack(alignment: .top) {
                                Image(systemName: a?.symbol ?? "circle").foregroundStyle(a?.color ?? .secondary)
                                Text(CardText.text(q, appLanguage)).font(.callout)
                            }
                        }
                    }
                }
                if !isNew {
                    Section {
                        Button(L.t("common.delete"), role: .destructive) { store.deleteMeal(meal.id); dismiss() }
                    }
                }
            }
            .navigationTitle(isNew ? L.t("meal.new") : L.t("meal.edit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("common.cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("common.save")) { save() }
                        .disabled(placeName.trimmingCharacters(in: .whitespaces).isEmpty && meal.dish.isEmpty)
                        .accessibilityIdentifier("meal.save")
                }
            }
            .onAppear { placeName = store.data.place(meal.placeID)?.name ?? "" }
            .sheet(isPresented: $limitPaywall) { PaywallView() }
        }
    }

    private func save() {
        if isNew, !Gate.canAddRecord(store.data, pro: purchases.hasPro) { limitPaywall = true; return }
        let name = placeName.trimmingCharacters(in: .whitespacesAndNewlines)
        meal.placeID = name.isEmpty ? nil : store.addPlace(name).id
        store.saveMeal(meal)
        RatingAsk.afterSave(store.data)
        onSaved()
        dismiss()
    }
}

var appLanguage: CardLanguage {
    let code = Locale.preferredLanguages.first ?? "en"
    if code.hasPrefix("ja") { return .ja }
    if code.hasPrefix("zh") { return .zh }
    if code.hasPrefix("ko") { return .ko }
    return .en
}
