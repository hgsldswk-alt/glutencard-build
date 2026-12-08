import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    static let brand = Color(hex: 0x01847F)
    static let cream = Color(hex: 0xF7F3E8)
    static let rose = Color(hex: 0xF9D2E4)
    static let amber = Color(hex: 0xE0A100)
    static let danger = Color(hex: 0xC62828)
    static let sleuth = Color(hex: 0x6A4C93)
    static let slate = Color(hex: 0x546E7A)
}

struct CardSurface: ViewModifier {
    var fill: Color = .white
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
    }
}

extension View {
    func surface(_ fill: Color = .white) -> some View { modifier(CardSurface(fill: fill)) }
}

struct StateBanner: View {
    var art: String? = nil
    var symbol: String
    var text: String
    var tint: Color
    var button: String?
    var buttonID: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            if let art, UIImage(named: art) != nil {
                Image(art).resizable().scaledToFit().frame(width: 150, height: 150)
            } else {
                Image(systemName: symbol)
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 76, height: 76)
                    .background(tint.opacity(0.12), in: Circle())
            }
            Text(text)
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            if let button, let action {
                Button(button, action: action)
                    .buttonStyle(.borderedProminent)
                    .tint(tint)
                    .accessibilityIdentifier(buttonID ?? "")
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

extension Answer {
    var color: Color {
        switch self {
        case .yes: .brand
        case .no: .danger
        case .unsure: .amber
        }
    }
    var symbol: String {
        switch self {
        case .yes: "checkmark.circle.fill"
        case .no: "xmark.circle.fill"
        case .unsure: "questionmark.circle.fill"
        }
    }
    var key: String { "a." + rawValue }
}

extension Symptom {
    var symbol: String {
        switch self {
        case .bloating: "circle.dotted"
        case .pain: "bolt.heart"
        case .diarrhea: "drop"
        case .nausea: "tornado"
        case .fatigue: "battery.25"
        case .headache: "brain.head.profile"
        case .rash: "allergens"
        case .brainfog: "cloud.fog"
        }
    }
}

extension Date {
    var short: String { formatted(date: .abbreviated, time: .shortened) }
}
