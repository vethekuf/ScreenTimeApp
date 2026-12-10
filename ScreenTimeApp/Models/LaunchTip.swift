import SwiftUI

/// Uygulama açılışında gösterilen, bilimsel kaynağa dayalı "neden → sonuç" ipucu.
/// İçerik `Resources/launch_tips_tr.json` dosyasından okunur.
struct LaunchTip: Codable, Identifiable, Hashable {
    let id: String
    let category: String
    let polarity: String      // "positive" | "negative"
    let cause: String
    let effect: String
    let detail: String
    let source: String
    let evidence: String      // strong | moderate | limited | guideline | theory
    let doi: String?

    var isPositive: Bool { polarity == "positive" }

    var accentColor: Color { isPositive ? .green : .orange }

    var polarityLabel: String { isPositive ? "Olumlu etki" : "Dikkat" }

    var polarityIcon: String { isPositive ? "arrow.up.heart.fill" : "exclamationmark.triangle.fill" }

    var evidenceLabel: String {
        switch evidence {
        case "strong": return "Güçlü kanıt (deneysel çalışma / meta-analiz)"
        case "moderate": return "Orta düzey kanıt (uzun süreli izlem / geniş örneklem)"
        case "limited": return "Sınırlı kanıt (küçük ya da tek çalışma)"
        case "guideline": return "Resmî kılavuz önerisi"
        default: return "Kuramsal çerçeve / uzman görüşü"
        }
    }

    var evidenceShort: String {
        switch evidence {
        case "strong": return "Güçlü kanıt"
        case "moderate": return "Orta kanıt"
        case "limited": return "Sınırlı kanıt"
        case "guideline": return "Kılavuz"
        default: return "Kuramsal"
        }
    }

    var evidenceIcon: String {
        switch evidence {
        case "strong": return "checkmark.seal.fill"
        case "moderate": return "checkmark.circle.fill"
        case "limited": return "questionmark.circle.fill"
        case "guideline": return "building.columns.fill"
        default: return "lightbulb.fill"
        }
    }

    var categoryIcon: String {
        switch category {
        case "Uyku": return "moon.stars.fill"
        case "Dikkat ve Öz Denetim": return "scope"
        case "Dil ve Konuşma": return "bubble.left.and.bubble.right.fill"
        case "Öğrenme": return "book.fill"
        case "Duygu ve Davranış": return "heart.fill"
        case "Hareket ve Beslenme": return "figure.run"
        case "Göz Sağlığı": return "eye.fill"
        case "İçerik ve Reklam": return "play.rectangle.fill"
        case "Aile ve Ebeveyn": return "person.3.fill"
        case "Geçişler ve Sınırlar": return "timer"
        default: return "sparkles"
        }
    }

    var doiURL: URL? {
        guard let doi, !doi.isEmpty else { return nil }
        return URL(string: "https://doi.org/\(doi)")
    }
}
