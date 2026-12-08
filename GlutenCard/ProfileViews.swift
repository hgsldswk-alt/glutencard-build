import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: Store
    @State private var profile = Profile()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if UIImage(named: "onboard") != nil {
                        Image("onboard").resizable().scaledToFit().frame(height: 180)
                    } else {
                        Image(systemName: "person.text.rectangle.fill")
                            .font(.system(size: 64)).foregroundStyle(Color.brand)
                            .frame(width: 120, height: 120)
                            .background(Color.rose.opacity(0.6), in: Circle())
                    }
                    Text(L.t("onboard.title")).font(.title2.bold()).multilineTextAlignment(.center)
                    AllergenGrid(selection: $profile.allergens)
                    Picker(L.t("profile.strictness"), selection: $profile.strictness) {
                        Text(L.t("strict.strict")).tag(Strictness.strict)
                        Text(L.t("strict.small")).tag(Strictness.small)
                    }
                    .pickerStyle(.segmented)
                    Button {
                        store.saveProfile(profile)
                    } label: {
                        Text(L.t("onboard.make")).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(profile.allergens.isEmpty)
                    .accessibilityIdentifier("onboard.make")
                }
                .padding(24)
            }
            .background(Color.cream.ignoresSafeArea())
        }
    }
}

struct AllergenGrid: View {
    @Binding var selection: Set<Allergen>
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 8) {
            ForEach(Allergen.allCases) { a in
                let on = selection.contains(a)
                Button {
                    if on { selection.remove(a) } else { selection.insert(a) }
                } label: {
                    HStack {
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        Text(L.t("allergen." + a.rawValue)).font(.subheadline).lineLimit(2).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(on ? Color.brand.opacity(0.15) : Color.white, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(on ? Color.brand : Color.primary)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("allergen.\(a.rawValue)")
            }
        }
    }
}

struct ProfileEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Binding var showPaywall: Bool
    @State private var profile = Profile()
    @State private var showKitchen = false

    var body: some View {
        NavigationStack {
            Form {
                Section(L.t("profile.allergens")) { AllergenGrid(selection: $profile.allergens) }
                Section {
                    Picker(L.t("profile.strictness"), selection: $profile.strictness) {
                        Text(L.t("strict.strict")).tag(Strictness.strict)
                        Text(L.t("strict.small")).tag(Strictness.small)
                    }
                    Picker(L.t("profile.style"), selection: $profile.style) {
                        ForEach(CardStyle.allCases) { Text(L.t("style." + $0.rawValue)).tag($0) }
                    }
                    .accessibilityIdentifier("profile.style")
                }
                Section(L.t("profile.scenes")) {
                    ForEach(DinerScene.allCases) { scene in
                        Button(L.t("scene." + scene.rawValue)) {
                            profile.extraPhrases = scene.phrases
                        }
                        .accessibilityIdentifier("scene.\(scene.rawValue)")
                    }
                    Button(L.t("kitchen.open")) { showKitchen = true }.accessibilityIdentifier("kitchen.open")
                }
                Section {
                    ForEach(CardText.libraryIDs, id: \.self) { id in
                        Toggle(isOn: Binding(
                            get: { profile.extraPhrases.contains(id) },
                            set: { on in
                                if on { profile.extraPhrases.append(id) } else { profile.extraPhrases.removeAll { $0 == id } }
                            })) {
                            Text(CardText.text(id, appLanguage)).font(.callout)
                        }
                        .accessibilityIdentifier("phrase.\(id)")
                    }
                } header: { Text(L.t("profile.phrases")) } footer: { Text(L.t("profile.phrases.footer")) }
                Section {
                    TextField(L.t("profile.freeline"), text: $profile.freeLine, axis: .vertical)
                        .accessibilityIdentifier("profile.freeline")
                } footer: { Text(L.t("profile.freeline.footer")) }
                Section {
                    TextField(L.t("profile.name"), text: $profile.name)
                    Toggle(L.t("profile.hidename"), isOn: $profile.hideName)
                    TextField(L.t("profile.pen"), text: $profile.penLocation)
                }
            }
            .navigationTitle(L.t("profile.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("common.cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("common.save")) {
                        profile.freeLine = String(profile.freeLine.prefix(140))
                        store.saveProfile(profile)
                        dismiss()
                    }
                    .disabled(profile.allergens.isEmpty)
                    .accessibilityIdentifier("profile.save")
                }
            }
            .onAppear { if let p = store.profile { profile = p } }
            .sheet(isPresented: $showKitchen) { KitchenCardView() }
        }
    }
}

struct KitchenCardView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let lang = store.data.cardLanguage
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(CardText.text("card.kitchen.title", lang)).font(.title.bold()).foregroundStyle(Color.brand)
                        .accessibilityIdentifier("kitchen.title")
                    ForEach(Array(CardText.kitchenIDs.enumerated()), id: \.element) { i, id in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(i + 1)").font(.headline).frame(width: 28, height: 28).background(Color.rose, in: Circle())
                            Text(CardText.text(id, lang)).font(.title3)
                        }
                    }
                }
                .surface()
                .padding()
            }
            .background(Color.cream.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("common.done")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    ShareButton(items: [kitchenText(lang)], label: L.t("share.card"), id: "kitchen.share")
                }
            }
        }
    }

    private func kitchenText(_ lang: CardLanguage) -> String {
        ([CardText.text("card.kitchen.title", lang)] + CardText.kitchenIDs.enumerated().map { "\($0.offset + 1). " + CardText.text($0.element, lang) }
            + ["— " + L.t("share.footer")]).joined(separator: "\n")
    }
}
