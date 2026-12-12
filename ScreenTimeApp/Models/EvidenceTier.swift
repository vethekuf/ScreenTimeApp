import SwiftUI

/// Kanıt etiketi: üç seviye. Metinler `activities_tr.json > kanitEtiketleri` ile aynıdır.
enum EvidenceTier: String, CaseIterable, Codable {
    case strong = "strong"
    case expert = "expert"
    case emerging = "emerging"

    var emoji: String {
        switch self {
        case .strong: return "✅"
        case .expert: return "📘"
        case .emerging: return "🔎"
        }
    }

    var title: String {
        switch self {
        case .strong: return "Güçlü bilgi"
        case .expert: return "Uzman önerisi"
        case .emerging: return "Yeni bulgu"
        }
    }

    var explanation: String {
        switch self {
        case .strong: return "Birçok araştırmada tekrar gösterilmiş"
        case .expert: return "Kurumların (AAP, DSÖ) resmî tavsiyesi"
        case .emerging: return "Yapılan bilimsel araştırmalarda gözlemlenmiştir"
        }
    }

    /// "✅ Güçlü bilgi"
    var label: String { emoji + " " + title }

    /// "✅ Güçlü bilgi: Birçok araştırmada tekrar gösterilmiş"
    var fullLabel: String { label + ": " + explanation }

    var color: Color {
        switch self {
        case .strong: return .green
        case .expert: return .blue
        case .emerging: return .purple
        }
    }

    /// Eski anahtarlar (launch_tips_tr.json "evidence", GeneralInsight) için varsayılan eşleme.
    init(legacyKey: String) {
        switch legacyKey {
        case "strong": self = .strong
        case "guideline", "theory": self = .expert
        default: self = .emerging
        }
    }

    /// İçerik JSON etiketi ("guclu" / "uzman" / "yeni"); tanınmazsa nil.
    init?(contentTag: String?) {
        switch contentTag {
        case "guclu": self = .strong
        case "uzman": self = .expert
        case "yeni": self = .emerging
        default: return nil
        }
    }

    init(_ level: AcademicFinding.EvidenceLevel) {
        switch level {
        case .strong: self = .strong
        case .moderate, .weak, .theoretical: self = .emerging
        }
    }
}
