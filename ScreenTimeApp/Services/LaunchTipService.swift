import Foundation

/// Açılış ipuçlarını yükler ve hepsi gösterilene kadar her seferinde
/// daha önce gösterilmemiş bir ipucu seçer. Hepsi bitince baştan başlar.
/// Yaş verilirse önce çocuğun yaşına uyan ipuçları arasından seçer.
final class LaunchTipService {
    static let shared = LaunchTipService()

    enum LoadError: Error {
        case fileNotFound
    }

    private let shownKey = "launchTip.shownIDs"
    private let lastKey = "launchTip.lastID"
    private let defaults: UserDefaults

    let allTips: [LaunchTip]

    /// Test edilebilir başlatıcı. Dosya okunamazsa liste boş kalır (uygulama çökmez).
    init(bundle: Bundle = .main, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.allTips = (try? LaunchTipService.loadTips(from: bundle)) ?? []
    }

    /// `launch_tips_tr.json` dosyasını çözer. Testlerde hata ayrıntısını görmek için ayrı tutulur.
    static func loadTips(from bundle: Bundle) throws -> [LaunchTip] {
        guard let url = bundle.url(forResource: "launch_tips_tr", withExtension: "json") else {
            throw LoadError.fileNotFound
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode([LaunchTip].self, from: data)
    }

    var shownCount: Int { min(shownIDs.count, allTips.count) }

    private var shownIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: shownKey) ?? []) }
        set { defaults.set(Array(newValue), forKey: shownKey) }
    }

    /// Yaşa uyan ipuçları (yaş nil ise hepsi)
    func tips(forAgeMonths ageMonths: Int?) -> [LaunchTip] {
        allTips.filter { $0.fits(ageMonths: ageMonths) }
    }

    /// Daha önce gösterilmemiş rastgele bir ipucu seçer. "Gösterildi" sayılması için
    /// ipucu ekranda açıldığında `markShown` çağrılır.
    /// ageMonths verilirse yaşa uyan ipuçları tercih edilir; uyan yoksa tüm liste kullanılır.
    func nextTip(ageMonths: Int? = nil) -> LaunchTip? {
        guard !allTips.isEmpty else { return nil }
        var pool = tips(forAgeMonths: ageMonths)
        if pool.isEmpty { pool = allTips }
        let shown = shownIDs
        var remaining = pool.filter { !shown.contains($0.id) }
        if remaining.isEmpty {
            remaining = pool
        }
        // Tur yeniden başladığında bir önceki ipucunun art arda gelmesini önle
        let last = defaults.string(forKey: lastKey)
        if remaining.count > 1, let last {
            remaining.removeAll { $0.id == last }
        }
        return remaining.randomElement()
    }

    /// İpucu kullanıcıya gerçekten gösterildiğinde çağrılır.
    func markShown(_ tip: LaunchTip) {
        let validIDs = Set(allTips.map(\.id))
        var shown = shownIDs.intersection(validIDs)
        if shown.count >= allTips.count { shown = [] }
        shown.insert(tip.id)
        shownIDs = shown
        defaults.set(tip.id, forKey: lastKey)
    }
}
