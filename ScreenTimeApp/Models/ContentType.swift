import Foundation
import SwiftData
import SwiftUI

enum ContentCategory: String, CaseIterable, Codable {
    case freeYouTube = "Serbest YouTube/İnternet"
    case controlledYouTubeKids = "Kontrollü YouTube Kids"
    case controlledNetflix = "Kontrollü Netflix/Disney+"
    case educationalApps = "Eğitim Uygulamaları"
    case chessApps = "Satranç Uygulamaları"
    case scienceVideos = "Bilimsel Deney Videoları"
    case writingApps = "Yazı/El Yazısı Uygulamaları"
    case audiobooks = "Sesli Kitap/Hikaye"
    case tvCartoons = "TV Çizgi Film (TRT Çocuk vb.)"
    case other = "Diğer"
    
    var icon: String {
        switch self {
        case .freeYouTube: return "play.rectangle.fill"
        case .controlledYouTubeKids: return "lock.shield.fill"
        case .controlledNetflix: return "tv.fill"
        case .educationalApps: return "graduationcap.fill"
        case .chessApps: return "crown.fill"
        case .scienceVideos: return "atom"
        case .writingApps: return "pencil.and.ruler.fill"
        case .audiobooks: return "headphones"
        case .tvCartoons: return "tv.and.hifispeaker.fill"
        case .other: return "questionmark.circle.fill"
        }
    }
    
    var colorHex: String {
        switch self {
        case .freeYouTube: return "#FF3B30"      // Kırmızı - riskli
        case .controlledYouTubeKids: return "#FF9F0A" // Turuncu - dikkat
        case .controlledNetflix: return "#FF9500"   // Turuncu
        case .educationalApps: return "#34C759"   // Yeşil - faydalı
        case .chessApps: return "#007AFF"         // Mavi
        case .scienceVideos: return "#5856D6"     // Mor
        case .writingApps: return "#AF52DE"       // Mor
        case .audiobooks: return "#FF2D92"        // Pembe
        case .tvCartoons: return "#5AC8FA"        // Açık mavi
        case .other: return "#8E8E93"             // Gri
        }
    }
    
    var riskLevel: RiskLevel {
        switch self {
        case .freeYouTube: return .high
        case .controlledYouTubeKids: return .medium
        case .controlledNetflix: return .medium
        case .educationalApps: return .low
        case .chessApps: return .low
        case .scienceVideos: return .low
        case .writingApps: return .low
        case .audiobooks: return .low
        case .tvCartoons: return .medium
        case .other: return .unknown
        }
    }
    
    var requiresCoViewing: Bool {
        switch self {
        case .freeYouTube, .controlledYouTubeKids, .controlledNetflix, .tvCartoons:
            return true
        default:
            return false
        }
    }
    
    var color: Color {
        Color(hex: colorHex)
    }

    /// Kısa ekran adı (kayıtlı değer `rawValue` değişmez)
    var shortName: String {
        switch self {
        case .freeYouTube: return "Serbest YouTube"
        case .controlledYouTubeKids: return "YouTube Kids"
        case .controlledNetflix: return "Netflix / Disney+"
        case .educationalApps: return "Eğitici Uygulama"
        case .chessApps: return "Satranç"
        case .scienceVideos: return "Bilim Videosu"
        case .writingApps: return "Yazı Uygulaması"
        case .audiobooks: return "Sesli Kitap"
        case .tvCartoons: return "TV Çizgi Film"
        case .other: return "Diğer"
        }
    }

    /// Kategorinin kısa açıklaması
    var hint: String {
        switch self {
        case .freeYouTube: return "Denetimsiz video, internet"
        case .controlledYouTubeKids: return "Onaylı içerik modu"
        case .controlledNetflix: return "Çocuk profili ile"
        case .educationalApps: return "Öğretici oyun ve uygulamalar"
        case .chessApps: return "Strateji ve satranç"
        case .scienceVideos: return "Deney ve keşif"
        case .writingApps: return "Harf ve el yazısı"
        case .audiobooks: return "Dinleme, hikâye"
        case .tvCartoons: return "TRT Çocuk vb. kanallar"
        case .other: return "Listede olmayan"
        }
    }
}

enum RiskLevel: String, Codable, CaseIterable {
    case low = "Düşük"
    case medium = "Orta"
    case high = "Yüksek"
    case unknown = "Bilinmiyor"
    
    var color: Color {
        switch self {
        case .low: return .green
        case .medium: return .orange
        case .high: return .red
        case .unknown: return .gray
        }
    }
}

enum DeviceType: String, CaseIterable, Codable {
    case iPhone = "iPhone"
    case iPad = "iPad"
    case tv = "Apple TV / Akıllı TV"
    case other = "Diğer"
    
    var icon: String {
        switch self {
        case .iPhone: return "iphone"
        case .iPad: return "ipad.landscape"
        case .tv: return "tv.fill"
        case .other: return "questionmark.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .iPhone: return .blue
        case .iPad: return .purple
        case .tv: return .green
        case .other: return .gray
        }
    }

    /// Ekranda gösterilen Türkçe ad (kayıtlı değer `rawValue` değişmez)
    var displayName: String {
        switch self {
        case .iPhone: return "Telefon"
        case .iPad: return "Tablet"
        case .tv: return "Televizyon"
        case .other: return "Diğer"
        }
    }
}

struct ContentRating: Codable {
    let appropriatenessScore: Int // 0-100
    let developmentalAppropriateness: String
    let flags: [ContentFlag]
    let recommendedAgeRange: String
    let coViewingRequired: Bool
    let educationalValue: EducationalValue
    let contentFlags: [String]
    let analyzedAt: Date
    
    enum EducationalValue: String, Codable {
        case high = "Yüksek"
        case medium = "Orta"
        case low = "Düşük"
        case none = "Yok"
    }
    
    enum ContentFlag: String, Codable, CaseIterable {
        case violence = "Şiddet/Korku"
        case fastPace = "Hızlı Tempo/Kesme"
        case commercialContent = "Ticari İçerik/Unboxing"
        case inappropriateLanguage = "Uygunsuz Dil"
        case scaryContent = "Korkutucu Maske/Karakter"
        case separationAnxiety = "Ebeveynden Ayrılma Teması"
        case addictiveDesign = "Bağımlılık Tasarımı (Otomatik Oynatma)"
        case lowEducationalValue = "Düşük Eğitsel Değer"
        case aiGenerated = "AI Üretilmiş İçerik"
        case inappropriateAds = "Uygunsuz Reklamlar"

        var displayName: String {
            switch self {
            case .violence: return "Şiddet / Korku"
            case .fastPace: return "Hızlı Tempo / Sık Sahne Değişimi"
            case .commercialContent: return "Ticari İçerik / Kutu Açılımı"
            case .inappropriateLanguage: return "Uygunsuz Dil"
            case .scaryContent: return "Korkutucu Maske / Karakter"
            case .separationAnxiety: return "Ebeveynden Ayrılma Teması"
            case .addictiveDesign: return "Bırakmayı Zorlaştıran Tasarım (Otomatik Oynatma)"
            case .lowEducationalValue: return "Düşük Eğitsel Değer"
            case .aiGenerated: return "Yapay Zekâ ile Üretilmiş İçerik"
            case .inappropriateAds: return "Uygunsuz Reklamlar"
            }
        }
    }
}

struct AcademicFinding: Codable, Identifiable {
    let id = UUID()
    let title: String
    let summary: String
    let citation: String
    let doi: String?
    let year: Int
    let evidenceLevel: EvidenceLevel
    let relevantContentTypes: [ContentCategory]
    let keyTakeaway: String
    let applicableAgeRange: String
    
    enum EvidenceLevel: String, Codable, CaseIterable {
        case strong = "Güçlü (RCT/Meta-analiz)"
        case moderate = "Orta (Kohort/Kesitsel)"
        case weak = "Zayıf (Uzman Görüşü/Küçük Örneklem)"
        case theoretical = "Kuramsal/Mekanistik"
    }
}

enum SessionContext: String, Codable, CaseIterable {
    case parentBusyCooking = "Yemek Yaparken"
    case parentBusyCleaning = "Çamaşır/Ev Toparlama"
    case parentBreak = "Kendi Mola/Descanso"
    case parentShower = "Duş/ Bakım"
    case childSick = "Çocuk Hasta"
    case childTired = "Çocuk Yorgun/Bitik"
    case regularRoutine = "Normal Rutin"
    case weekendMorning = "Hafta Sonu Sabah"
    case travel = "Yolculuk/Gezi"
    case guestVisit = "Misafir Var"
    case tantrum = "Öfke Nöbeti/Sakinleştirme"
    case other = "Diğer"

    /// Ekranda gösterilen Türkçe ad (kayıtlı değer `rawValue` değişmez)
    var displayName: String {
        switch self {
        case .parentBusyCleaning: return "Ev İşi (Çamaşır, Toparlama)"
        case .parentBreak: return "Ebeveynin dinlenme molası"
        case .parentShower: return "Duş / Kişisel Bakım"
        case .childTired: return "Çocuk Yorgun"
        case .tantrum: return "Zor bir an / sakinleşme ihtiyacı"
        default: return rawValue
        }
    }

    var icon: String {
        switch self {
        case .parentBusyCooking: return "frying.pan.fill"
        case .parentBusyCleaning: return "washer.fill"
        case .parentBreak: return "cup.and.saucer.fill"
        case .parentShower: return "shower.fill"
        case .childSick: return "cross.case.fill"
        case .childTired: return "zzz"
        case .regularRoutine: return "calendar"
        case .weekendMorning: return "sunrise.fill"
        case .travel: return "car.fill"
        case .guestVisit: return "person.2.fill"
        case .tantrum: return "cloud.bolt.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
    
    var isInstrumentalUse: Bool {
        switch self {
        case .parentBusyCooking, .parentBusyCleaning, .parentBreak, .parentShower:
            return true
        default:
            return false
        }
    }
    
    var riskLevel: RiskLevel {
        switch self {
        case .tantrum: return .high
        case .childTired: return .medium
        case .parentBusyCooking, .parentBusyCleaning, .parentBreak, .parentShower: return .medium
        case .regularRoutine, .weekendMorning, .childSick: return .low
        default: return .medium
        }
    }
}
