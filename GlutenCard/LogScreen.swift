import SwiftUI

enum LogItem: Identifiable {
    case meal(Meal), symptom(SymptomEntry)
    var id: UUID { switch self { case .meal(let m): m.id; case .symptom(let s): s.id } }
    var date: Date { switch self { case .meal(let m): m.date; case .symptom(let s): s.date } }
}

struct LogScreen: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Binding var showPaywall: Bool
    @State private var showSymptom = false
    @State private var editMeal: Meal?

    private var items: [LogItem] {
        (store.data.meals.map(LogItem.meal) + store.data.symptoms.map(LogItem.symptom)).sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                if items.isEmpty {
                    StateBanner(symbol: "list.bullet.rectangle", text: L.t("log.empty"), tint: .brand)
                        .frame(maxHeight: .infinity)
                } else {
                    List {
                        if store.data.recordCount >= AppData.freeRecordLimit {
                            Label(L.t("log.limit"), systemImage: "bookmark.slash").foregroundStyle(Color.brand)
                                .accessibilityIdentifier("log.limit")
                        }
                        ForEach(items) { item in
                            switch item {
                            case .meal(let m):
                                Button { editMeal = m } label: { MealRow(meal: m) }.buttonStyle(.plain)
                            case .symptom(let s):
                                SymptomRow(entry: s)
                                    .swipeActions { Button(role: .destructive) { store.deleteSymptom(s.id) } label: { Label(L.t("common.delete"), systemImage: "trash") } }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
                Button { if Gate.canAddRecord(store.data, pro: purchases.hasPro) { showSymptom = true } else { showPaywall = true } } label: {
                    Label(L.t("log.unwell"), systemImage: "magnifyingglass")
                        .font(.headline)
                        .padding(.horizontal, 20).padding(.vertical, 14)
                        .background(Color.sleuth, in: Capsule())
                        .foregroundStyle(.white)
                        .shadow(radius: 6, y: 3)
                }
                .padding(20)
                .accessibilityIdentifier("log.unwell")
            }
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(L.t("tab.log"))
            .sheet(isPresented: $showSymptom) { SymptomSheet(showPaywall: $showPaywall) }
            .sheet(item: $editMeal) { m in MealEditor(meal: m, showPaywall: $showPaywall) }
        }
    }
}

struct SymptomRow: View {
    var entry: SymptomEntry
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "bandage.fill").foregroundStyle(Color.sleuth)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.symptoms.sorted { $0.rawValue < $1.rawValue }.map { L.t("symptom." + $0.rawValue) }.joined(separator: " · "))
                Text(entry.date.short).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct SymptomSheet: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss
    @Binding var showPaywall: Bool
    @State private var entry = SymptomEntry()
    @State private var saved = false
    @State private var limitPaywall = false

    var body: some View {
        NavigationStack {
            Form {
                if !saved {
                    Section(L.t("symptom.what")) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 8) {
                            ForEach(Symptom.allCases) { s in
                                let on = entry.symptoms.contains(s)
                                Button {
                                    if on { entry.symptoms.remove(s) } else { entry.symptoms.insert(s) }
                                } label: {
                                    Label(L.t("symptom." + s.rawValue), systemImage: s.symbol)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(10)
                                        .background(on ? Color.sleuth : Color.sleuth.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                                        .foregroundStyle(on ? Color.white : Color.primary)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("symptom.\(s.rawValue)")
                            }
                        }
                        DatePicker(L.t("symptom.when"), selection: $entry.date)
                    }
                    Section {
                        Button(L.t("symptom.find")) { save() }
                            .disabled(entry.symptoms.isEmpty)
                            .accessibilityIdentifier("symptom.save")
                    }
                } else {
                    DetectiveResult(entryID: entry.id, showPaywall: $showPaywall)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(L.t("detective.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L.t("common.done")) { dismiss() }.accessibilityIdentifier("symptom.done") } }
            .sheet(isPresented: $limitPaywall) { PaywallView() }
        }
    }

    private func save() {
        guard Gate.canAddRecord(store.data, pro: purchases.hasPro) else { limitPaywall = true; return }
        store.addSymptom(entry)
        saved = true
    }
}

struct DetectiveResult: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    var entryID: UUID
    @Binding var showPaywall: Bool
    @State private var blamed: UUID?
    @State private var localPaywall = false

    var body: some View {
        let data = store.data
        let ranked = Detective.rank(symptoms: data.symptoms, meals: data.meals)
        Section {
            if ranked.isEmpty {
                StateBanner(symbol: "magnifyingglass", text: L.t("detective.nomeals"), tint: .sleuth)
            } else if !Detective.enoughData(data.symptoms) {
                StateBanner(art: "detective", symbol: "magnifyingglass", text: L.t("detective.more"), tint: .sleuth)
            }
        }
        if !ranked.isEmpty && !purchases.hasPro {
            Section(L.t("detective.suspects")) {
                Button { localPaywall = true } label: {
                    Label(L.f("detective.teaser %lld", ranked.count), systemImage: "lock.fill").font(.headline).foregroundStyle(Color.sleuth)
                }
                .accessibilityIdentifier("detective.teaser")
                ForEach(Array(ranked.prefix(3).enumerated()), id: \.element.lastMeal) { index, _ in
                    HStack {
                        Text("\(L.t("detective.hidden")) \(index + 1)").font(.headline).redacted(reason: .placeholder)
                        Spacer()
                        Image(systemName: "lock.fill").foregroundStyle(.secondary)
                    }
                }
            }
            Section { Text(L.t("detective.disclaimer")).font(.footnote).foregroundStyle(.secondary) }
                .sheet(isPresented: $localPaywall) { PaywallView() }
        } else if !ranked.isEmpty {
            Section(L.t("detective.suspects")) {
                ForEach(Array(ranked.enumerated()), id: \.element.lastMeal) { index, s in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(data.place(s.placeID)?.name ?? (s.dish.isEmpty ? L.t("meal.untitled") : s.dish)).font(.headline)
                            if !s.dish.isEmpty, s.placeID != nil { Text(s.dish).font(.caption).foregroundStyle(.secondary) }
                            if purchases.hasPro || index == 0 {
                                Text(L.f("detective.hits %lld", s.hits)).font(.subheadline.bold()).foregroundStyle(Color.sleuth)
                                    .lineLimit(1).minimumScaleFactor(0.85)
                            } else {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Button(blamed == s.lastMeal ? L.t("detective.marked") : L.t("detective.blame")) {
                            store.blame(meal: s.lastMeal, symptom: entryID)
                            blamed = s.lastMeal
                        }
                        .buttonStyle(.bordered).tint(.danger)
                        .disabled(blamed != nil)
                        .accessibilityIdentifier("detective.blame.\(index)")
                    }
                }
                if !purchases.hasPro, ranked.count > 1 {
                    Button(L.t("detective.unlock")) { localPaywall = true }.accessibilityIdentifier("detective.unlock")
                }
            }
            Section { Text(L.t("detective.disclaimer")).font(.footnote).foregroundStyle(.secondary) }
                .sheet(isPresented: $localPaywall) { PaywallView() }
        }
    }
}
