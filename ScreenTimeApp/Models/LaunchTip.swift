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
    // v1.2: hepsi isteğe bağlı (eski kayıtlarda yok). Ad değiştirmeyin; JSON anahtarlarıdır.
    let title: String?
    let topic: String?
    /// "guclu" | "uzman" | "yeni"
    let evidenceTag: String?
    let ageMinMonths: Int?
    let ageMaxMonths: Int?
    let pmid: String?
    let sourceIds: [String]?

    /// Üç seviyeli kanıt etiketi. evidenceTag yoksa eski "evidence" anahtarından varsayılan eşleme.
    var tier: EvidenceTier {
        EvidenceTier(contentTag: evidenceTag) ?? EvidenceTier(legacyKey: evidence)
    }

    /// Liste ve kartlarda gösterilen başlık
    var displayTitle: String {
        if let title, !title.isEmpty { return title }
        return cause
    }

    /// Yaş aralığına uyuyor mu? Yaş bilinmiyorsa her ipucu uyar.
    func fits(ageMonths: Int?) -> Bool {
        guard let m = ageMonths else { return true }
        return m >= (ageMinMonths ?? 0) && m <= (ageMaxMonths ?? 216)
    }

    var isPositive: Bool { polarity == "positive" }

    var accentColor: Color { isPositive ? .green : .orange }

    var polarityLabel: String { isPositive ? "Olumlu etki" : "Dikkat" }

    var polarityIcon: String { isPositive ? "arrow.up.heart.fill" : "exclamationmark.triangle.fill" }

    /// "Güçlü bilgi: Birçok araştırmada tekrar gösterilmiş" (emoji yok; simge ayrı)
    var evidenceLabel: String { tier.title + ": " + tier.explanation }

    /// "Güçlü bilgi" / "Uzman önerisi" / "Yeni bulgu"
    var evidenceShort: String { tier.title }

    var evidenceIcon: String {
        switch tier {
        case .strong: return "checkmark.seal.fill"
        case .expert: return "building.columns.fill"
        case .emerging: return "magnifyingglass.circle.fill"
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
        case "Olumlu Kullanım": return "hand.thumbsup.fill"
        default: return "sparkles"
        }
    }

    var doiURL: URL? {
        guard let doi, !doi.isEmpty else { return nil }
        return URL(string: "https://doi.org/\(doi)")
    }
}
