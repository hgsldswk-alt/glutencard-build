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
                        .tabItem { Label(L.t("tab.card"), systemImage: "person.text.rectangle") }
                        .tag(Tab.card)
                    PlacesScreen(showPaywall: $showPaywall)
                        .tabItem { Label(L.t("tab.places"), systemImage: "fork.knife") }
                        .tag(Tab.places)
                    LogScreen(showPaywall: $showPaywall)
                        .tabItem { Label(L.t("tab.log"), systemImage: "list.bullet.rectangle") }
                        .tag(Tab.log)
                }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .onOpenURL { url in
            _ = store.importCode(url.absoluteString.removingPercentEncoding ?? url.absoluteString)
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
