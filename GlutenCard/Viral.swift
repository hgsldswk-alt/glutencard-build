import CoreImage.CIFilterBuiltins
import StoreKit
import SwiftUI

enum AppLink {
    static var url: URL {
        let id = (Bundle.main.object(forInfoDictionaryKey: "APP_STORE_ID") as? String) ?? ""
        if !id.isEmpty, let url = URL(string: "https://apps.apple.com/app/id\(id)") { return url }
        return URL(string: "https://hgsldswk-alt.github.io/glutencard-support/")!
    }
}

enum QRCode {
    static func image(_ text: String, size: CGFloat = 220) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scale = size / output.extent.width
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cg = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

struct DownloadQR: View {
    var body: some View {
        HStack(spacing: 10) {
            if let qr = QRCode.image(AppLink.url.absoluteString, size: 120) {
                Image(uiImage: qr).interpolation(.none).resizable().frame(width: 56, height: 56)
            }
            Text(L.t("share.footer")).font(.caption).foregroundStyle(.secondary)
        }
    }
}

enum Milestone {
    static let steps = [1, 5, 10, 25, 50]

    static func reached(safePlaces: Int) -> Int? { steps.last { $0 <= safePlaces } }

    static func safePlaceCount(_ data: AppData) -> Int {
        Set(data.meals.filter { $0.outcome == .safe }.compactMap(\.placeID)).count
    }
}

struct MilestoneBanner: View {
    @EnvironmentObject var store: Store
    @AppStorage("milestone.seen") private var seen = 0

    var body: some View {
        let count = Milestone.safePlaceCount(store.data)
        if let step = Milestone.reached(safePlaces: count), step > seen {
            VStack(alignment: .leading, spacing: 8) {
                Label(L.f("milestone.title %lld", step), systemImage: "rosette").font(.headline).foregroundStyle(Color.brand)
                HStack {
                    ShareButton(items: [L.f("milestone.share %lld", step) + "\n" + AppLink.url.absoluteString + "\n#glutenfree #celiac"],
                                label: L.t("milestone.sharebutton"), id: "milestone.share")
                    Spacer()
                    Button(L.t("common.close")) { seen = step }.font(.caption).accessibilityIdentifier("milestone.close")
                }
            }
            .surface(Color.rose.opacity(0.35))
            .accessibilityIdentifier("milestone.banner")
        }
    }
}

enum RatingAsk {
    @MainActor
    static func afterSave(_ data: AppData) {
        guard !Launch.uiTesting else { return }
        let safe = data.meals.filter { $0.outcome == .safe }.count
        let key = "rating.asked"
        guard safe >= 3, !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
            AppStore.requestReview(in: scene)
        }
    }
}
