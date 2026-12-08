import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss
    @Binding var showPaywall: Bool
    @State private var importText = ""
    @State private var importResult: Bool?
    @State private var showYearSick = false

    var body: some View {
        NavigationStack {
            Form {
                if !purchases.hasPro {
                    Section {
                        Button { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showPaywall = true } } label: {
                            Label(L.t("settings.unlock"), systemImage: "star.circle.fill").font(.headline)
                        }
                        .accessibilityIdentifier("settings.unlock")
                    }
                }
                Section(L.t("settings.tools")) {
                    NavigationLink(L.t("ingredients.title")) { IngredientsView() }.accessibilityIdentifier("settings.ingredients")
                    NavigationLink(L.t("report.title")) { ReportView(showPaywall: $showPaywall) }.accessibilityIdentifier("settings.report")
                }
                Section {
                    if let p = store.profile {
                        ShareButton(items: [ShareCode.encode(p)], label: L.t("settings.sharecode"), id: "settings.sharecode")
                    }
                    TextField(L.t("settings.import.placeholder"), text: $importText, axis: .vertical)
                        .accessibilityIdentifier("settings.import.field")
                    Button(L.t("settings.import")) { importResult = store.importCode(importText) }
                        .disabled(importText.isEmpty)
                        .accessibilityIdentifier("settings.import")
                    if let importResult {
                        Text(L.t(importResult ? "settings.import.ok" : "settings.import.bad"))
                            .foregroundStyle(importResult ? Color.brand : Color.danger)
                            .accessibilityIdentifier("settings.import.result")
                    }
                } header: { Text(L.t("settings.share")) } footer: { Text(L.t("settings.share.footer")) }
                Section {
                    Button(L.t("settings.restore")) { Task { await purchases.restore() } }
                    if let m = purchases.message { Text(m).font(.caption) }
                    Link(L.t("settings.feedback"), destination: URL(string: "mailto:2522855586@qq.com?subject=Gluten%20Card")!)
                    Link(L.t("settings.privacy"), destination: URL(string: "https://hgsldswk-alt.github.io/glutencard-support/")!)
                }
                Section {
                    Text(L.t("settings.disclaimer")).font(.caption).foregroundStyle(.secondary)
                    Text(L.t("settings.credits")).font(.caption2).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L.t("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L.t("common.done")) { dismiss() } } }
        }
    }
}

struct IngredientsView: View {
    @State private var query = ""
    var body: some View {
        List {
            Section { Text(L.t("ingredients.note")).font(.caption).foregroundStyle(.secondary) }
            ForEach(Ingredients.search(query)) { item in
                HStack {
                    VStack(alignment: .leading) {
                        Text(item.name)
                        if !item.aliases.isEmpty { Text(item.aliases.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary) }
                    }
                    Spacer()
                    Text(L.t("verdict." + item.verdict.rawValue)).font(.caption.bold())
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(color(item.verdict).opacity(0.15), in: Capsule())
                        .foregroundStyle(color(item.verdict))
                }
            }
        }
        .searchable(text: $query)
        .navigationTitle(L.t("ingredients.title"))
    }

    private func color(_ v: IngredientVerdict) -> Color {
        switch v { case .contains: .danger; case .free: .brand; case .check: .amber }
    }
}

struct ReportView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Binding var showPaywall: Bool
    @State private var showSick = false
    @State private var pdfURL: URL?
    @State private var localPaywall = false

    var body: some View {
        let stats = store.data.monthStats(Date())
        let yearSafe = store.data.yearSafePlaces(Date())
        Form {
            Section(L.t("report.month")) {
                LabeledContent(L.t("report.safemeals"), value: "\(stats.safeMeals)")
                LabeledContent(L.t("report.safeplaces"), value: "\(stats.safePlaces)")
                LabeledContent(L.t("report.sickdays"), value: "\(stats.sickDays)")
            }
            Section {
                Text(L.f("report.year %lld", yearSafe)).font(.title3.bold()).foregroundStyle(Color.brand)
                    .accessibilityIdentifier("report.year")
                Toggle(L.t("report.showsick"), isOn: $showSick)
                if purchases.hasPro {
                    ShareButton(items: [yearText(yearSafe)], label: L.t("report.shareyear"), id: "report.shareyear")
                    if let pdfURL {
                        ShareButton(items: [pdfURL], label: L.t("report.pdf"), id: "report.pdf")
                    } else {
                        Button(L.t("report.makepdf")) { pdfURL = ReportPDF.make(data: store.data) }.accessibilityIdentifier("report.makepdf")
                    }
                } else {
                    Button(L.t("report.unlock")) { localPaywall = true }.accessibilityIdentifier("report.unlock")
                }
            } header: { Text(L.t("report.yearrecap")) }
        }
        .navigationTitle(L.t("report.title"))
        .sheet(isPresented: $localPaywall) { PaywallView() }
    }

    private func yearText(_ safe: Int) -> String {
        var lines = [L.f("report.year %lld", safe)]
        if showSick { lines.append(L.f("report.year.sick %lld", store.data.symptoms.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .year) }.count)) }
        lines.append("— " + L.t("share.footer"))
        return lines.joined(separator: "\n")
    }
}

enum ReportPDF {
    @MainActor
    static func make(data: AppData) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("GlutenCard-report.pdf")
        let meals = data.meals.sorted { $0.date > $1.date }.prefix(60)
        let content = VStack(alignment: .leading, spacing: 6) {
            Text(L.t("report.title")).font(.title.bold())
            Text(Date().formatted(date: .long, time: .omitted)).foregroundStyle(.secondary)
            ForEach(Array(meals)) { m in
                Text("\(m.date.formatted(date: .numeric, time: .omitted))  \(data.place(m.placeID)?.name ?? "")  \(m.dish)  \(L.t("outcome." + m.outcome.rawValue))")
                    .font(.caption)
            }
        }
        .padding(32).frame(width: 595, alignment: .leading)
        let renderer = ImageRenderer(content: content)
        var ok = false
        renderer.render { size, draw in
            var box = CGRect(x: 0, y: 0, width: 595, height: max(842, size.height))
            guard let ctx = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            ctx.beginPDFPage(nil)
            ctx.translateBy(x: 0, y: box.height - size.height)
            draw(ctx)
            ctx.endPDFPage()
            ctx.closePDF()
            ok = true
        }
        return ok ? url : nil
    }
}
