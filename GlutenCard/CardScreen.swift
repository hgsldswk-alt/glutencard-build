import SwiftUI

struct DiningCard: View {
    var profile: Profile
    var lang: CardLanguage
    var showName: Bool

    private var big: Bool { profile.style == .large }
    private var accent: Color {
        switch profile.style {
        case .clean: .brand
        case .large: .brand
        case .kids: Color(hex: 0xD8578F)
        case .business: Color(hex: 0x263238)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: big ? 14 : 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(profile.isCeliac ? CardText.text("card.celiac.title", lang) : CardText.text("card.allergy.title", lang))
                    .font(big ? .largeTitle.bold() : .title2.bold())
                    .foregroundStyle(accent)
                    .accessibilityIdentifier("card.title")
                Spacer(minLength: 4)
                if profile.style == .kids { Text("🧒").font(.title) }
            }
            if showName, !profile.name.isEmpty {
                Text(profile.name).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            if profile.isCeliac {
                Text(CardText.text("card.celiac.body", lang)).font(big ? .title3 : .body)
            }
            Text(CardText.text(profile.strictness == .strict ? "card.trace.strict" : "card.trace.small", lang))
                .font(big ? .title3.weight(.semibold) : .callout.weight(.semibold))
            let others = Allergen.allCases.filter { profile.allergens.contains($0) && ($0 != .gluten || !profile.isCeliac) }
            if !others.isEmpty {
                Text(CardText.text("card.avoid", lang)).font(.callout)
                ForEach(others) { a in
                    Label(a.name(lang), systemImage: "exclamationmark.triangle.fill")
                        .font(big ? .title3.bold() : .body.bold())
                        .foregroundStyle(Color.danger)
                }
            }
            ForEach(profile.extraPhrases, id: \.self) { id in
                Label(CardText.text(id, lang), systemImage: "circle.fill")
                    .labelStyle(BulletLabel())
                    .font(big ? .title3 : .body)
            }
            if !profile.freeLine.isEmpty {
                Text("\(profile.freeLine) \(CardText.text("card.custom.original", lang))")
                    .font(.callout.italic())
            }
            Text(CardText.text("card.ask", lang)).font(.callout).foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 2))
    }
}

struct BulletLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Circle().fill(Color.brand).frame(width: 6, height: 6).offset(y: -2)
            configuration.title
        }
    }
}

struct LanguageBar: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Binding var showPaywall: Bool
    @State private var pending: CardLanguage?

    private var currentFree: CardLanguage? { store.data.freeLanguages.first { $0 != .en } }
    private var dialogTitle: String {
        guard let lang = pending else { return "" }
        if let old = currentFree, !Gate.canAddFreeLanguage(store.data) { return L.f("lang.free.swap %@ %@", old.nativeName, lang.nativeName) }
        return L.f("lang.free.claim %@", lang.nativeName)
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CardLanguage.allCases) { lang in
                    let selected = store.data.cardLanguage == lang
                    let locked = !Gate.canUse(lang, data: store.data, pro: purchases.hasPro) && !Gate.canAddFreeLanguage(store.data)
                    Button {
                        if store.setLanguage(lang, pro: purchases.hasPro) { return }
                        if Gate.canAddFreeLanguage(store.data) || Gate.canSwapFreeLanguage(store.data) { pending = lang } else { showPaywall = true }
                    } label: {
                        HStack(spacing: 4) {
                            Text(lang.flag)
                            Text(lang.nativeName).font(.subheadline.weight(selected ? .bold : .regular))
                            if locked { Image(systemName: "lock.fill").font(.caption2) }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(selected ? Color.brand : Color.white, in: Capsule())
                        .foregroundStyle(selected ? Color.white : Color.primary)
                    }
                    .accessibilityIdentifier("lang.\(lang.rawValue)")
                }
            }
            .padding(.horizontal)
        }
        .confirmationDialog(dialogTitle, isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible) {
            if let lang = pending {
                Button(L.t("lang.free.confirm")) {
                    if Gate.canAddFreeLanguage(store.data) { store.claimFreeLanguage(lang) } else { store.swapFreeLanguage(to: lang) }
                    pending = nil
                }
                .accessibilityIdentifier("lang.free.confirm")
                Button(L.t("lang.free.unlock")) { pending = nil; showPaywall = true }.accessibilityIdentifier("lang.free.unlock")
            }
        } message: {
            Text(L.f("lang.free.note %lld", Gate.freeSwapDays))
        }
    }
}

struct CardScreen: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Binding var showPaywall: Bool
    @State private var answers: [String: Answer] = [:]
    @State private var showEmergency = false
    @State private var showEditor = false
    @State private var showSettings = false
    @State private var mealDraft: Meal?
    @State private var showSymptom = false
    @State private var showMine = false

    private var lang: CardLanguage { store.data.cardLanguage }

    var body: some View {
        NavigationStack {
            ScrollView {
              ScrollViewReader { proxy in
                VStack(spacing: 16) {
                    LanguageBar(showPaywall: $showPaywall)
                    if let profile = store.profile {
                        DiningCard(profile: profile, lang: lang, showName: !profile.hideName)
                            .padding(.horizontal)
                            .onLongPressGesture { showEmergency = true }
                            .accessibilityElement(children: .contain)
                            .accessibilityIdentifier("card.main")
                        Button { showEmergency = true } label: {
                            Label(L.t("card.emergency.open"), systemImage: "cross.case.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.danger)
                        }
                        .accessibilityIdentifier("card.emergency")
                        if lang != appLanguage {
                            Button { withAnimation { showMine.toggle() } } label: {
                                Label(L.t(showMine ? "card.mine.hide" : "card.mine.show"), systemImage: "character.bubble")
                                    .font(.footnote)
                            }
                            .accessibilityIdentifier("card.mine")
                            if showMine {
                                DiningCard(profile: profile, lang: appLanguage, showName: false)
                                    .scaleEffect(0.92)
                                    .opacity(0.85)
                                    .padding(.horizontal)
                                    .accessibilityElement(children: .contain)
                                    .accessibilityIdentifier("card.mine.copy")
                            }
                        }
                    }
                    ChecklistPanel(lang: lang, answers: $answers) {
                        if Gate.canAddRecord(store.data, pro: purchases.hasPro) { mealDraft = Meal(answers: answers) } else { showPaywall = true }
                    }
                    .padding(.horizontal)
                    DetectiveTeaser { if Gate.canAddRecord(store.data, pro: purchases.hasPro) { showSymptom = true } else { showPaywall = true } }
                        .padding(.horizontal)
                }
                .padding(.vertical)
                .padding(.bottom, Launch.screenshots ? 240 : 0)
                .onChange(of: answers.count) { _, count in
                    guard Launch.screenshots, count == CardText.checklistIDs.count else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { proxy.scrollTo("q.end.0", anchor: .top) }
                }
              }
            }
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle(L.t("tab.card"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Launch.screenshots ? AnyShapeStyle(Color.cream) : AnyShapeStyle(.regularMaterial), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityIdentifier("settings.open")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showEditor = true } label: { Image(systemName: "slider.horizontal.3") }
                        .accessibilityIdentifier("card.edit")
                    if let profile = store.profile {
                        ShareButton(items: CardShare.items(profile: profile, lang: lang), label: L.t("share.card"), id: "card.share")
                            .labelStyle(.iconOnly)
                    }
                }
            }
            .fullScreenCover(isPresented: $showEmergency) {
                if let profile = store.profile { EmergencyView(profile: profile, lang: lang) }
            }
            .sheet(isPresented: $showEditor) { ProfileEditor(showPaywall: $showPaywall) }
            .sheet(isPresented: $showSettings) { SettingsView(showPaywall: $showPaywall) }
            .sheet(item: $mealDraft) { draft in
                MealEditor(meal: draft, showPaywall: $showPaywall) { answers = [:] }
            }
            .sheet(isPresented: $showSymptom) { SymptomSheet(showPaywall: $showPaywall) }
        }
    }
}

struct ChecklistPanel: View {
    var lang: CardLanguage
    @Binding var answers: [String: Answer]
    var onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L.t("checklist.title"), systemImage: "checklist").font(.headline)
                Spacer()
                if !answers.isEmpty {
                    Button(L.t("checklist.clear")) { answers = [:] }.font(.caption)
                        .accessibilityIdentifier("checklist.clear")
                }
            }
            Text(CardText.text("card.checklist.title", lang)).font(.subheadline).foregroundStyle(.secondary)
            ForEach(Array(CardText.checklistIDs.enumerated()), id: \.element) { index, q in
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(index + 1). \(CardText.text(q, lang))").font(.body).id("q.\(index)")
                    HStack(spacing: 8) {
                        ForEach(Answer.allCases, id: \.self) { a in
                            let on = answers[q] == a
                            Button {
                                answers[q] = a
                            } label: {
                                Label(CardText.text(a.key, lang), systemImage: a.symbol)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 7)
                                    .frame(maxWidth: .infinity)
                                    .background(on ? a.color : a.color.opacity(0.1), in: Capsule())
                                    .foregroundStyle(on ? Color.white : a.color)
                            }
                            .accessibilityIdentifier("q.\(index).\(a.rawValue)")
                        }
                    }
                }
                .padding(.vertical, 4)
                .overlay(alignment: .bottom) { Color.clear.frame(height: 1).id("q.end.\(index)") }
            }
            if answers.count == CardText.checklistIDs.count {
                let open = Checklist.open(answers)
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: open.isEmpty ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(open.isEmpty ? Color.brand : Color.amber)
                    Text(open.isEmpty ? L.t("checklist.allclear") : L.f("checklist.open %lld", open.count))
                        .font(.subheadline.weight(.semibold))
                }
                .accessibilityIdentifier("checklist.result")
                Button(action: onSave) {
                    Label(L.t("checklist.save"), systemImage: "fork.knife.circle.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(open.isEmpty ? .brand : .amber)
                .accessibilityIdentifier("checklist.save")
            }
        }
        .surface()
    }
}

struct DetectiveTeaser: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass.circle.fill").font(.system(size: 34)).foregroundStyle(Color.sleuth)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("detective.title")).font(.headline).foregroundStyle(.primary)
                    Text(L.t("detective.teaser")).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .surface(Color.sleuth.opacity(0.08))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("detective.open")
    }
}

struct EmergencyView: View {
    var profile: Profile
    var lang: CardLanguage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.danger.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Image(systemName: "cross.case.fill").font(.system(size: 56))
                    Text(CardText.text("e.title", lang)).font(.largeTitle.bold())
                        .accessibilityIdentifier("emergency.title")
                    Text(CardText.text("e.call", lang)).font(.title.bold())
                    Text("\(CardText.text("e.number", lang)): \(lang.emergencyNumber)").font(.title2.monospacedDigit())
                    if !profile.penLocation.isEmpty {
                        Text(CardText.text("e.pen", lang)).font(.title3.bold())
                        Text("\(profile.penLocation) \(CardText.text("card.custom.original", lang))").font(.title3)
                    }
                    let list = Allergen.allCases.filter { profile.allergens.contains($0) }
                    Text(list.map { $0.name(lang) }.joined(separator: " · ")).font(.headline)
                }
                .foregroundStyle(.white)
                .padding(24)
                .padding(.top, 40)
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill").font(.system(size: 34)).foregroundStyle(.white.opacity(0.9))
            }
            .padding()
            .accessibilityIdentifier("emergency.close")
        }
    }
}

enum CardShare {
    @MainActor
    static func items(profile: Profile, lang: CardLanguage) -> [Any] {
        var items: [Any] = [text(profile: profile, lang: lang)]
        if let image = image(profile: profile, lang: lang) { items.insert(image, at: 0) }
        return items
    }

    static func text(profile: Profile, lang: CardLanguage) -> String {
        var lines = [profile.isCeliac ? CardText.text("card.celiac.title", lang) : CardText.text("card.allergy.title", lang)]
        if profile.isCeliac { lines.append(CardText.text("card.celiac.body", lang)) }
        lines.append(CardText.text(profile.strictness == .strict ? "card.trace.strict" : "card.trace.small", lang))
        let others = Allergen.allCases.filter { profile.allergens.contains($0) && ($0 != .gluten || !profile.isCeliac) }
        if !others.isEmpty { lines.append(CardText.text("card.avoid", lang) + " " + others.map { $0.name(lang) }.joined(separator: ", ")) }
        lines += profile.extraPhrases.map { CardText.text($0, lang) }
        if !profile.freeLine.isEmpty { lines.append(profile.freeLine) }
        lines.append(CardText.text("card.ask", lang))
        lines.append("— " + L.t("share.footer"))
        return lines.joined(separator: "\n")
    }

    @MainActor
    static func image(profile: Profile, lang: CardLanguage) -> UIImage? {
        let view = VStack(spacing: 10) {
            DiningCard(profile: profile, lang: lang, showName: !profile.hideName)
            DownloadQR()
        }
        .padding(24).frame(width: 390).background(Color.cream)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        return renderer.uiImage
    }
}
