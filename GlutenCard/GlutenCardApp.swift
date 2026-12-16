import SwiftUI

@main
struct GlutenCardApp: App {
    @StateObject private var store = Store()
    @StateObject private var purchases = Purchases()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(purchases)
                .tint(.brand)
                .task { await purchases.start() }
        }
    }
}

enum Tab: Hashable { case card, places, log }

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @State private var tab: Tab = .card
    @State private var showPaywall = Launch.uiTesting && Launch.has("-paywall")

    var body: some View {
        Group {
            if store.profile == nil {
                OnboardingView()
            } else {
                TabView(selection: $tab) {
                    CardScreen(showPaywall: $showPaywall)
                        .tabItem { Label(L.t("tab.card"), systemImage: "person.text.rectangle").accessibilityIdentifier("tab.card") }
                        .tag(Tab.card)
                    PlacesScreen(showPaywall: $showPaywall)
                        .tabItem { Label(L.t("tab.places"), systemImage: "fork.knife").accessibilityIdentifier("tab.places") }
                        .tag(Tab.places)
                    LogScreen(showPaywall: $showPaywall)
                        .tabItem { Label(L.t("tab.log"), systemImage: "list.bullet.rectangle").accessibilityIdentifier("tab.log") }
                        .tag(Tab.log)
                }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .onOpenURL { url in
            let text = url.absoluteString.removingPercentEncoding ?? url.absoluteString
            store.prepareImport(text)
        }
        .sheet(item: store.importBinding(inSettings: false)) { draft in
            CardImportPreview(draft: draft)
        }
    }
}

extension Store {
    func importBinding(inSettings: Bool) -> Binding<CardImportDraft?> {
        Binding(get: {
            self.pendingImport?.inSettings == inSettings ? self.pendingImport : nil
        }, set: { value in
            if value == nil, self.pendingImport?.inSettings == inSettings { self.cancelImport() }
        })
    }
}

struct CardImportPreview: View {
    @EnvironmentObject var store: Store
    let draft: CardImportDraft
    var onImported: () -> Void = {}

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(L.t(draft.existing ? "settings.import.existing" : "settings.import.confirm"))
                        .font(.subheadline)
                        .accessibilityIdentifier("import.preview")
                    DiningCard(profile: draft.profile, lang: appLanguage, showName: false)
                        .environment(\.colorScheme, .light)
                    Button {
                        if store.confirmImport(draft.id) { onImported() }
                    } label: {
                        Text(L.t("settings.import")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .accessibilityIdentifier("import.confirm")
                }
                .padding()
            }
            .navigationTitle(L.t("settings.import"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("common.cancel")) { store.cancelImport() }
                        .accessibilityIdentifier("import.cancel")
                }
            }
        }
    }
}

struct ShareButton: View {
    var items: [Any]
    var label: String
    var id: String
    @State private var present = false

    var body: some View {
        Button { present = true } label: { Label(label, systemImage: "square.and.arrow.up") }
            .accessibilityIdentifier(id)
            .sheet(isPresented: $present) {
                if Launch.uiTesting {
                    VStack(spacing: 16) {
                        Text(L.t("share.ready")).font(.headline).accessibilityIdentifier("share.requested")
                        if (id == "report.shareyear" || id == "milestone.share"), let text = items.first as? String {
                            Text(text).accessibilityIdentifier("share.summary")
                        }
                        Button(L.t("common.close")) { present = false }.accessibilityIdentifier("share.close")
                    }
                    .presentationDetents([.medium])
                } else {
                    ActivitySheet(items: items)
                }
            }
    }
}

struct ActivitySheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
