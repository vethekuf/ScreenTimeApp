import Foundation
import SwiftData
import SwiftUI

/// Ekransız etkinlik türü. rawValue veritabanına yazılır: ASCII ve SABİT, asla değiştirmeyin.
/// rawValue'lar `Resources/activities_tr.json` içindeki `kategoriler[].id` ile birebir aynıdır.
/// `other` ("diger") yalnızca uygulamada vardır (serbest not); JSON'da karşılığı yoktur.
enum ScreenFreeCategory: String, CaseIterable, Codable, Identifiable {
    case movement = "hareket_acik_hava"
    case language = "dil_kitap"
    case creativity = "yaraticilik_sanat"
    case mind = "zihin_problem"
    case social = "aile_sosyal"
    case lifeSkills = "gunluk_beceri"
    case rest = "dinlenme"
    case other = "diger"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .movement: return "Hareket ve açık hava"
        case .language: return "Dil ve kitap"
        case .creativity: return "Yaratıcılık ve sanat"
        case .mind: return "Zihin ve problem çözme"
        case .social: return "Aile ve sosyal"
        case .lifeSkills: return "Günlük yaşam becerileri"
        case .rest: return "Dinlenme"
        case .other: return "Diğer / serbest not"
        }
    }

    var shortTitle: String {
        switch self {
        case .movement: return "Hareket"
        case .language: return "Dil ve kitap"
        case .creativity: return "Yaratıcılık"
        case .mind: return "Zihin"
        case .social: return "Aile ve sosyal"
        case .lifeSkills: return "Günlük beceriler"
        case .rest: return "Dinlenme"
        case .other: return "Diğer"
        }
    }

    /// Varsayılan simge. Katalogdaki simge varsa o tercih edilir (SafeSymbol ile).
    var icon: String {
        switch self {
        case .movement: return "figure.run"
        case .language: return "book.fill"
        case .creativity: return "paintpalette.fill"
        case .mind: return "puzzlepiece.fill"
        case .social: return "person.3.fill"
        case .lifeSkills: return "tshirt.fill"
        case .rest: return "moon.stars.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .movement: return .green
        case .language: return .indigo
        case .creativity: return .pink
        case .mind: return .orange
        case .social: return .teal
        case .lifeSkills: return .brown
        case .rest: return .mint
        case .other: return .gray
        }
    }

    /// Kategorinin varsayılan gelişim alanı (dinlenme / diğer hiçbir alana sayılmaz)
    var developmentArea: DevelopmentArea? {
        switch self {
        case .movement: return .movement
        case .language: return .language
        case .creativity: return .creativity
        case .mind: return .mind
        case .social: return .social
        case .lifeSkills: return .lifeSkills
        case .rest, .other: return nil
        }
    }
}

/// Haftalık gelişim alanları. rawValue rapor JSON'unda anahtar olarak saklanır: SABİT.
/// rawValue'lar `activities_tr.json` içindeki `gelisimAlanlari[].id` ile birebir aynıdır.
enum DevelopmentArea: String, CaseIterable, Codable, Identifiable {
    case movement = "hareket"
    case language = "dil"
    case social = "sosyal"
    case creativity = "yaraticilik"
    case mind = "zihin"
    case lifeSkills = "gunluk"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .movement: return "Hareket"
        case .language: return "Dil"
        case .social: return "Sosyal"
        case .creativity: return "Yaratıcılık"
        case .mind: return "Zihin"
        case .lifeSkills: return "Günlük beceriler"
        }
    }

    var icon: String {
        switch self {
        case .movement: return "figure.run"
        case .language: return "bubble.left.and.bubble.right.fill"
        case .social: return "person.2.fill"
        case .creativity: return "paintpalette.fill"
        case .mind: return "puzzlepiece.fill"
        case .lifeSkills: return "tshirt.fill"
        }
    }

    var color: Color {
        switch self {
        case .movement: return .green
        case .language: return .indigo
        case .social: return .teal
        case .creativity: return .pink
        case .mind: return .orange
        case .lifeSkills: return .brown
        }
    }
}

/// "Kiminle?" seçenekleri. rawValue ScreenFreeActivity.companionsRaw'a yazılır: ASCII, SABİT, virgül içermez.
enum ActivityCompanion: String, CaseIterable, Codable, Identifiable {
    case alone = "alone"
    case parent = "parent"
    case sibling = "sibling"
    case grandparent = "grandparent"
    case friend = "friend"
    case teacher = "teacher"
    case team = "team"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .alone: return "Tek başına"
        case .parent: return "Ebeveynle"
        case .sibling: return "Kardeşle"
        case .grandparent: return "Büyükanne / büyükbaba"
        case .friend: return "Arkadaşla"
        case .teacher: return "Öğretmen / eğitmen"
        case .team: return "Takım / kulüp"
        }
    }

    var icon: String {
        switch self {
        case .alone: return "person.fill"
        case .parent: return "figure.and.child.holdinghands"
        case .sibling: return "person.2.fill"
        case .grandparent: return "person.2.wave.2.fill"
        case .friend: return "face.smiling"
        case .teacher: return "graduationcap.fill"
        case .team: return "person.3.fill"
        }
    }

    var isAdult: Bool {
        self == .parent || self == .grandparent || self == .teacher
    }

    /// 0-2 yaşta "Tek başına" gizli; "Takım / kulüp" yalnızca 13 yaş (156 ay) ve üstü.
    static func options(forAgeMonths months: Int?) -> [ActivityCompanion] {
        let m = months ?? 72
        return allCases.filter { companion in
            if companion == .alone && m < 24 { return false }
            if companion == .team && m < 156 { return false }
            return true
        }
    }
}

/// Ekransız etkinlik kaydı. Tüm alanların varsayılanı var (yeni tablo, güvenli geçiş).
@Model
final class ScreenFreeActivity {
    var id: UUID = UUID()
    var childId: UUID = UUID()
    var startTime: Date = Date()
    var durationMinutes: Int = 0
    var categoryRaw: String = "diger"
    /// Katalogdaki etkinlik kimliği (`etkinlikler[].id`); serbest not ise boş
    var activityKey: String = ""
    /// Ekranda gösterilen ad (katalogdan kopyalanır ya da ebeveynin yazdığı serbest metin)
    var title: String = ""
    var note: String = ""
    /// "Kiminle?" çoklu seçim: ActivityCompanion.rawValue'ları virgülle ayrılmış. Boş = belirtilmedi.
    var companionsRaw: String = ""
    /// "Süre bilinmiyor": durationMinutes 0 tutulur; dakika toplamlarına katılmaz, kayıt sayısına katılır.
    var durationUnknown: Bool = false
    /// "Ekrandan sonra ne yaptı?" sorusundan eklendiyse ilgili ScreenSession.id
    var afterSessionId: UUID? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        childId: UUID,
        startTime: Date,
        durationMinutes: Int,
        category: ScreenFreeCategory,
        activityKey: String = "",
        title: String,
        note: String = "",
        companions: [ActivityCompanion] = [],
        durationUnknown: Bool = false,
        afterSessionId: UUID? = nil
    ) {
        self.id = UUID()
        self.childId = childId
        self.startTime = startTime
        self.durationMinutes = durationUnknown ? 0 : max(0, durationMinutes)
        self.categoryRaw = category.rawValue
        self.activityKey = activityKey
        self.title = title
        self.note = note
        self.companionsRaw = companions.map { $0.rawValue }.joined(separator: ",")
        self.durationUnknown = durationUnknown
        self.afterSessionId = afterSessionId
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var category: ScreenFreeCategory {
        get { ScreenFreeCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var companions: [ActivityCompanion] {
        get { companionsRaw.split(separator: ",").compactMap { ActivityCompanion(rawValue: String($0)) } }
        set { companionsRaw = newValue.map { $0.rawValue }.joined(separator: ",") }
    }

    /// Bir yetişkinle (ebeveyn, büyükanne/büyükbaba, öğretmen) birlikte mi
    var withAdult: Bool {
        companions.contains { $0.isAdult }
    }

    var endTime: Date {
        startTime.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }

    var displayTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? category.shortTitle : title
    }

    /// Verilen aralığa düşen dakika (gece yarısını geçen kayıt doğru güne bölünür)
    func minutes(from start: Date, to end: Date) -> Int {
        let s = max(startTime, start)
        let e = min(endTime, end)
        guard e > s else { return 0 }
        return Int(e.timeIntervalSince(s) / 60)
    }

    /// Kayıt aralıkla kesişiyor mu? Süresi 0 olan kayıt başlangıç anına göre değerlendirilir.
    func overlaps(from start: Date, to end: Date) -> Bool {
        if durationMinutes <= 0 {
            return startTime >= start && startTime < end
        }
        return startTime < end && endTime > start
    }
}

/// "Ekransız Gün Olarak İşaretle". Günde çocuk başına en fazla 1 kayıt (ScreenFreeDayService bunu sağlar).
@Model
final class ScreenFreeDayMark {
    var id: UUID = UUID()
    var childId: UUID = UUID()
    /// Günün başlangıcı (startOfDay)
    var day: Date = Date()
    var note: String = ""
    var createdAt: Date = Date()

    init(childId: UUID, day: Date, note: String = "") {
        self.id = UUID()
        self.childId = childId
        self.day = Calendar.current.startOfDay(for: day)
        self.note = note
        self.createdAt = Date()
    }
}
