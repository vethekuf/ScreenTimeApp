import Foundation

/// Ekransız etkinlik seçeneği (katalogdaki bir etkinlik). P3 de kullanabilir.
struct ScreenFreeOption: Identifiable, Hashable {
    /// CatalogActivity.id
    let key: String
    let title: String
    /// SafeSymbol ile çözülmüş simge adı
    let icon: String
    let category: ScreenFreeCategory

    var id: String { key }
}

/// Etkinlik kaydından sonra gösterilen kazanım notu
struct GainNote: Hashable {
    let headline: String
    let body: String
    /// nil → kanıt etiketi rozeti GÖSTERİLMEZ
    let tier: EvidenceTier?
    let source: String?
    let fullCitation: String?
    let doi: String?
}

/// Son kullanılan bir ekransız etkinlik (katalogdan ya da serbest metin). "Son kullanılanlar" çipleri için.
struct RecentScreenFree: Identifiable, Hashable {
    let key: String
    let title: String
    let icon: String
    let category: ScreenFreeCategory
    let minutes: Int
    let durationUnknown: Bool

    var id: String { category.rawValue + "|" + key + "|" + title }
}

/// ContentCatalog (P1) üstünde ince sarmalayıcı. JSON'u kendisi okumaz.
enum ScreenFreeCatalog {
    /// Kayıtlardan son kullanılan farklı etkinlikler (en yeni önce). `activities` sırası önemsizdir.
    static func recent(from activities: [ScreenFreeActivity], childId: UUID?, limit: Int = 6) -> [RecentScreenFree] {
        let sorted = activities
            .filter { childId == nil || $0.childId == childId }
            .sorted { $0.createdAt > $1.createdAt }
        var seen = Set<String>()
        var result: [RecentScreenFree] = []
        for activity in sorted {
            let title = activity.displayTitle
            let identity = activity.activityKey.isEmpty ? "t:" + title.lowercased() : "k:" + activity.activityKey
            guard seen.insert(identity).inserted else { continue }
            let icon = option(forKey: activity.activityKey)?.icon ?? self.icon(for: activity.category)
            result.append(RecentScreenFree(key: activity.activityKey,
                                           title: title,
                                           icon: icon,
                                           category: activity.category,
                                           minutes: activity.durationMinutes,
                                           durationUnknown: activity.durationUnknown))
            if result.count >= limit { break }
        }
        return result
    }

    /// Kategorideki, yaşa uyan etkinlikler (katalog sırasıyla)
    static func options(for category: ScreenFreeCategory, ageMonths: Int?) -> [ScreenFreeOption] {
        ContentCatalog.activities(for: category, ageMonths: ageMonths).map(makeOption)
    }

    static func option(forKey key: String) -> ScreenFreeOption? {
        guard let activity = ContentCatalog.activity(id: key) else { return nil }
        return makeOption(activity)
    }

    /// Kategorinin simgesi (katalogda varsa o, yoksa uygulamadaki varsayılan)
    static func icon(for category: ScreenFreeCategory) -> String {
        if let entry = ContentCatalog.category(category) {
            return SafeSymbol.name(entry.sembol, fallback: entry.sembolYedek ?? category.icon)
        }
        return category.icon
    }

    /// Kazanım notu: etkinliğin kazanimNotu'u, yoksa kategorinin yaşa uyan kazanimNotlari'ndan biri.
    /// `minutes`: bugün bu kategoride kaydedilen toplam dakika (süre hedefi metni için; {kalan}/{kayitli} doldurulur).
    static func gainNote(category: ScreenFreeCategory, activityKey: String?, minutes: Int, ageMonths: Int?) -> GainNote {
        let activity = activityKey.flatMap { ContentCatalog.activity(id: $0) }
        let headline = activity?.ad ?? category.title

        var bodyText = ""
        var tier: EvidenceTier?
        var sourceIds: [String] = []

        if let activity, let note = activity.kazanimNotu, !note.isEmpty {
            bodyText = note
            tier = activity.tier
            sourceIds = activity.kaynakIdleri ?? []
        } else {
            let notes = (ContentCatalog.category(category)?.kazanimNotlari ?? []).filter { note in
                guard let m = ageMonths else { return true }
                if let minAge = note.yasMinAy, m < minAge { return false }
                if let maxAge = note.yasMaxAy, m > maxAge { return false }
                return true
            }
            if !notes.isEmpty {
                let dayIndex = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
                let note = notes[dayIndex % notes.count]
                bodyText = note.metin
                tier = note.tier
                sourceIds = note.kaynakIdleri ?? []
            }
        }

        if bodyText.isEmpty {
            bodyText = "Ekran dışında geçen her an; hareket, oyun ve birlikte zaman çocuğun gelişimini destekleyebilir."
            tier = nil
            sourceIds = []
        }

        if let goalText = goalText(category: category, activityKey: activityKey, minutes: minutes, ageMonths: ageMonths) {
            bodyText += "\n\n" + goalText
        }

        let source = sourceIds.lazy.compactMap { ContentCatalog.source(id: $0) }.first
        return GainNote(headline: headline,
                        body: bodyText,
                        tier: tier,
                        source: source.map { $0.kisa ?? $0.kunye },
                        fullCitation: source?.kunye,
                        doi: source?.doi)
    }

    /// Yaşa uyan dakika hedefinin metni. Tahmini yoğunluk hedefleri için kutlama yapılmaz.
    static func goalText(category: ScreenFreeCategory, activityKey: String?, minutes: Int, ageMonths: Int?) -> String? {
        guard ageMonths != nil else { return nil }
        let goals = ContentCatalog.goals(for: category, ageMonths: ageMonths)
        for goal in goals {
            guard let target = goal.hedefDakikaGunluk, target > 0 else { continue }
            if let related = goal.ilgiliEtkinlikIdleri, !related.isEmpty {
                guard let key = activityKey, related.contains(key) else { continue }
            }
            let recorded = max(0, minutes)
            if goal.isEstimatedIntensity {
                guard let text = goal.metinHedefAltinda else { continue }
                return fill(text, remaining: max(0, target - recorded), recorded: recorded)
                    + " (" + ContentCatalog.estimatedIntensityNote + ")"
            }
            if recorded >= target, let text = goal.metinHedefeUlasti {
                return fill(text, remaining: 0, recorded: recorded)
            }
            if let text = goal.metinHedefAltinda {
                return fill(text, remaining: target - recorded, recorded: recorded)
            }
        }
        return nil
    }

    private static func fill(_ text: String, remaining: Int, recorded: Int) -> String {
        text.replacingOccurrences(of: "{kalan}", with: String(remaining))
            .replacingOccurrences(of: "{kayitli}", with: String(recorded))
    }

    private static func makeOption(_ activity: CatalogActivity) -> ScreenFreeOption {
        ScreenFreeOption(key: activity.id,
                         title: activity.ad,
                         icon: SafeSymbol.name(activity.sembol, fallback: activity.sembolYedek ?? activity.category.icon),
                         category: activity.category)
    }
}
