import Foundation

// MARK: - Katalog türleri (Resources/activities_tr.json)
// Alan adları JSON anahtarlarıyla birebir aynıdır. Zorunlu olmayan her alan Optional'dır;
// içerik dosyasına yeni anahtar eklenmesi çözmeyi bozmaz.

struct CatalogArea: Codable, Hashable, Identifiable {
    let id: String
    let ad: String
    let sembol: String
    let sembolYedek: String?
    let aciklama: String?
}

struct CatalogNote: Codable, Hashable, Identifiable {
    let id: String
    let metin: String
    /// "guclu" | "uzman" | "yeni" | nil (nil: kanıt iddiası yok, etiket rozeti gösterilmez)
    let etiket: String?
    let kaynakIdleri: [String]?
    let not: String?
    let yasMinAy: Int?
    let yasMaxAy: Int?

    var tier: EvidenceTier? { EvidenceTier(contentTag: etiket) }
}

struct CatalogSubGoal: Codable, Hashable {
    let olcut: String?
    let hedefDakikaGunluk: Int?
}

struct CatalogGoal: Codable, Hashable, Identifiable {
    let id: String
    let yasMinAy: Int
    let yasMaxAy: Int
    let olcut: String
    let hedefDakikaGunluk: Int?
    let hedefGunHaftalik: Int?
    let hedefSayiHaftalik: Int?
    let hedefAraligiSaat: [Double]?
    let hedefTipi: String?
    let altHedef: CatalogSubGoal?
    let ilgiliEtkinlikIdleri: [String]?
    let hedefAciklama: String?
    let metinHedefAltinda: String?
    let metinHedefeUlasti: String?
    let etiket: String?
    let kaynakIdleri: [String]?

    var tier: EvidenceTier? { EvidenceTier(contentTag: etiket) }

    /// Orta-yüksek yoğunluk uygulama tarafından ölçülemez: yalnızca "tahmini" olarak gösterilir,
    /// hedefe ulaşma kutlaması ve rozet tetiklemesi yapılmaz.
    var isEstimatedIntensity: Bool { olcut == "orta_yuksek_yogunluk_dakika" }

    func fits(ageMonths: Int) -> Bool { ageMonths >= yasMinAy && ageMonths <= yasMaxAy }
}

struct CatalogCategory: Codable, Hashable, Identifiable {
    let id: String
    let ad: String
    let sembol: String
    let sembolYedek: String?
    let renkOnerisi: String?
    let kazanimNotlari: [CatalogNote]?
    let sureHedefleri: [CatalogGoal]?
    let uyarilar: [CatalogNote]?
    let sureNotu: String?
}

struct CatalogActivity: Codable, Hashable, Identifiable {
    let id: String
    let ad: String
    let kategoriId: String
    let sembol: String
    let sembolYedek: String?
    let alanlar: [String]
    let yasMinAy: Int
    let yasMaxAy: Int
    /// "hafif" | "orta_yuksek" | "degisken" (editoryal tahmin)
    let yogunlukTahmini: String?
    let kazanimNotu: String?
    let etiket: String?
    let kaynakIdleri: [String]?

    var tier: EvidenceTier? { EvidenceTier(contentTag: etiket) }
    var category: ScreenFreeCategory { ScreenFreeCategory(rawValue: kategoriId) ?? .other }

    func fits(ageMonths: Int?) -> Bool {
        guard let m = ageMonths else { return true }
        return m >= yasMinAy && m <= yasMaxAy
    }
}

struct CatalogBadgeCondition: Codable, Hashable {
    let tip: String
    let kategoriId: String?
    let etkinlikIdleri: [String]?
    let esik: Int?
    /// "hafta" | "tumu"
    let donem: String?
}

struct CatalogBadge: Codable, Hashable, Identifiable {
    let id: String
    let ad: String
    let sembol: String
    let sembolYedek: String?
    let metin: String
    let yasMaxAy: Int?
    let kosul: CatalogBadgeCondition
}

struct CatalogPlanGroup: Codable, Hashable, Identifiable {
    let id: String
    let ad: String
}

struct CatalogPlanRule: Codable, Hashable, Identifiable {
    let id: String
    let grupId: String
    let baslik: String
    let sembol: String
    let sembolYedek: String?
    let yasMinAy: Int
    let yasMaxAy: Int
    let gerekce: String?
    let etiket: String?
    let kaynakIdleri: [String]?

    var tier: EvidenceTier? { EvidenceTier(contentTag: etiket) }
}

struct CatalogOnboardingStep: Codable, Hashable {
    let sira: Int
    let sembol: String
    let sembolYedek: String?
    let baslik: String
    let metin: String
    let dugme: String?
}

struct CatalogSource: Codable, Hashable, Identifiable {
    let id: String
    let kunye: String
    let kisa: String?
    let doi: String?
    let pmid: String?
    let url: String?
    let tur: String?

    var doiURL: URL? {
        guard let doi, !doi.isEmpty else { return nil }
        return URL(string: "https://doi.org/" + doi)
    }
}

/// Katalogdaki tüm veriler
struct ContentCatalogData {
    var categories: [CatalogCategory] = []
    var activities: [CatalogActivity] = []
    var areas: [CatalogArea] = []
    var badges: [CatalogBadge] = []
    var planGroups: [CatalogPlanGroup] = []
    var planRules: [CatalogPlanRule] = []
    var onboardingSteps: [CatalogOnboardingStep] = []
    var sources: [CatalogSource] = []
    /// DevelopmentArea.rawValue -> öneri cümleleri
    var areaSuggestions: [String: [String]] = [:]

    init() {}
}

enum ContentCatalogError: Error {
    case fileNotFound
}

// MARK: - Okuyucu

enum ContentCatalog {
    static let resourceName = "activities_tr"

    /// "Tahmini" hedeflerin altında gösterilen açıklama
    static let estimatedIntensityNote = "Yoğunluk, seçilen etkinliğe göre tahmin edilir; uygulama ölçmez."

    /// Uygulama paketinden bir kez okunur. Okunamazsa boş veri döner (uygulama çökmez).
    static let shared: ContentCatalogData = {
        do {
            return try load()
        } catch {
            print("Etkinlik kataloğu okunamadı: \(error)")
            return ContentCatalogData()
        }
    }()

    /// Hata fırlatan sürüm (testler bunu kullanır).
    static func load(from bundle: Bundle = .main) throws -> ContentCatalogData {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json") else {
            throw ContentCatalogError.fileNotFound
        }
        let data = try Data(contentsOf: url)
        return try decode(data)
    }

    static func decode(_ data: Data) throws -> ContentCatalogData {
        let root = try JSONDecoder().decode(CatalogRoot.self, from: data)
        var result = ContentCatalogData()
        result.categories = root.kategoriler?.items ?? []
        result.activities = root.etkinlikler?.items ?? []
        result.areas = root.gelisimAlanlari?.items ?? []
        result.badges = root.rozetler?.liste?.items ?? []
        result.planGroups = root.medyaPlaniKurallari?.gruplar?.items ?? []
        result.planRules = root.medyaPlaniKurallari?.kurallar?.items ?? []
        result.onboardingSteps = (root.tanitim?.adimlar?.items ?? []).sorted { $0.sira < $1.sira }
        result.sources = root.kaynaklar?.items ?? []

        // alanOneriCumleleri karışık tiplidir ("aciklama" metin, diğerleri dizi): ayrıca okunur.
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let suggestions = object["alanOneriCumleleri"] as? [String: Any] {
            for (key, value) in suggestions {
                if let list = value as? [String] {
                    result.areaSuggestions[key] = list
                }
            }
        }
        return result
    }

    // MARK: Sorgular

    static func activities(for category: ScreenFreeCategory, ageMonths: Int?) -> [CatalogActivity] {
        shared.activities.filter { $0.kategoriId == category.rawValue && $0.fits(ageMonths: ageMonths) }
    }

    static func activity(id: String) -> CatalogActivity? {
        guard !id.isEmpty else { return nil }
        return shared.activities.first { $0.id == id }
    }

    static func category(_ category: ScreenFreeCategory) -> CatalogCategory? {
        shared.categories.first { $0.id == category.rawValue }
    }

    static func source(id: String) -> CatalogSource? {
        shared.sources.first { $0.id == id }
    }

    static func areaSuggestions(_ area: DevelopmentArea) -> [String] {
        shared.areaSuggestions[area.rawValue] ?? []
    }

    static func badges(ageMonths: Int?) -> [CatalogBadge] {
        shared.badges.filter { badge in
            guard let m = ageMonths, let maxAge = badge.yasMaxAy else { return true }
            return m <= maxAge
        }
    }

    static func planRules(ageMonths: Int?) -> [CatalogPlanRule] {
        shared.planRules.filter { rule in
            guard let m = ageMonths else { return true }
            return m >= rule.yasMinAy && m <= rule.yasMaxAy
        }
    }

    static var planGroups: [CatalogPlanGroup] { shared.planGroups }

    static var onboardingSteps: [CatalogOnboardingStep] { shared.onboardingSteps }

    /// Kategorinin yaşa uyan süre hedefleri
    static func goals(for category: ScreenFreeCategory, ageMonths: Int?) -> [CatalogGoal] {
        let all = self.category(category)?.sureHedefleri ?? []
        guard let m = ageMonths else { return all }
        return all.filter { $0.fits(ageMonths: m) }
    }

    /// Etkinliğin gelişim alanları; etkinlik katalogda yoksa kategorinin varsayılan alanı.
    static func areas(activityKey: String, category: ScreenFreeCategory) -> [DevelopmentArea] {
        if let activity = activity(id: activityKey) {
            let list = activity.alanlar.compactMap { DevelopmentArea(rawValue: $0) }
            if !list.isEmpty { return list }
        }
        if let area = category.developmentArea { return [area] }
        return []
    }
}

// MARK: - Çözme yardımcıları

/// Bozuk tek bir öğe tüm listeyi düşürmesin diye öğeleri tek tek çözer, çözülemeyeni atlar.
private struct LossyList<Element: Decodable>: Decodable {
    var items: [Element] = []

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var result: [Element] = []
        while !container.isAtEnd {
            if let value = try? container.decode(Element.self) {
                result.append(value)
            } else if (try? container.decode(SkippedValue.self)) == nil {
                break
            }
        }
        items = result
    }
}

private struct SkippedValue: Decodable {
    init(from decoder: Decoder) throws {}
}

private struct CatalogRoot: Decodable {
    let kategoriler: LossyList<CatalogCategory>?
    let etkinlikler: LossyList<CatalogActivity>?
    let gelisimAlanlari: LossyList<CatalogArea>?
    let rozetler: BadgeBlock?
    let medyaPlaniKurallari: PlanBlock?
    let tanitim: OnboardingBlock?
    let kaynaklar: LossyList<CatalogSource>?

    struct BadgeBlock: Decodable {
        let liste: LossyList<CatalogBadge>?
    }

    struct PlanBlock: Decodable {
        let gruplar: LossyList<CatalogPlanGroup>?
        let kurallar: LossyList<CatalogPlanRule>?
    }

    struct OnboardingBlock: Decodable {
        let adimlar: LossyList<CatalogOnboardingStep>?
    }
}
