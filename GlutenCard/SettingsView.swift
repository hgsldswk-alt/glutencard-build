import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss
    @Binding var showPaywall: Bool
    @State private var importText = ""
    @State private var importResult: Bool?
    @FocusState private var enteringCode: Bool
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
                    TextField(L.t("settings.import.placeholder"), text: $importText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($enteringCode)
                        .onSubmit { enteringCode = false }
                        .onChange(of: importText) { _, value in
                            if !value.isEmpty { importResult = nil }
                        }
                        .accessibilityIdentifier("settings.import.field")
                    Button(L.t("settings.import")) {
                        enteringCode = false
                        importResult = nil
                        if !store.prepareImport(importText, pasted: true) { importResult = false }
                    }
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
            .scrollDismissesKeyboard(.immediately)
            .sheet(item: store.importBinding(inSettings: true)) { draft in
                CardImportPreview(draft: draft) {
                    if draft.pasted {
                        importText = ""
                        importResult = true
                    }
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
        let now = Date()
        let stats = store.data.monthStats(now)
        let recap = YearRecap(data: store.data, year: now, includeSymptoms: showSick)
        Form {
            Section(L.t("report.month")) {
                LabeledContent(L.t("report.safemeals"), value: "\(stats.safeMeals)")
                LabeledContent(L.t("report.safeplaces"), value: "\(stats.safePlaces)")
                LabeledContent(L.t("report.sickdays"), value: "\(stats.sickDays)")
            }
            Section {
                Text(recap.title).font(.title3.bold()).foregroundStyle(Color.brand)
                    .accessibilityIdentifier("report.year")
                Toggle(L.t("report.showsick"), isOn: $showSick)
                    .accessibilityIdentifier("report.showsick")
                if purchases.hasPro {
                    ShareButton(items: [recap.shareText], label: L.t("report.shareyear"), id: "report.shareyear")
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
}

struct YearRecap {
    let title: String
    let shareText: String

    init(data: AppData, year: Date, includeSymptoms: Bool, calendar: Calendar = .current) {
        let headline = L.f("report.year %lld", data.yearSafePlaces(year, calendar: calendar))
        title = headline
        var lines = [headline]
        if includeSymptoms {
            let entries = data.symptoms.filter { calendar.isDate($0.date, equalTo: year, toGranularity: .year) }.count
            lines.append(L.f("report.year.sick %lld", entries))
        }
        lines.append("— " + L.t("share.footer"))
        shareText = lines.joined(separator: "\n")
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
