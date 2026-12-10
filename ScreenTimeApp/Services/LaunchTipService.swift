import Foundation

/// Açılış ipuçlarını yükler ve hepsi gösterilene kadar her seferinde
/// daha önce gösterilmemiş bir ipucu seçer. Hepsi bitince baştan başlar.
final class LaunchTipService {
    static let shared = LaunchTipService()

    private let shownKey = "launchTip.shownIDs"
    private let lastKey = "launchTip.lastID"
    private let defaults = UserDefaults.standard

    let allTips: [LaunchTip]

    private init() {
        if let url = Bundle.main.url(forResource: "launch_tips_tr", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let tips = try? JSONDecoder().decode([LaunchTip].self, from: data) {
            allTips = tips
        } else {
            allTips = []
        }
    }

    var shownCount: Int { min(shownIDs.count, allTips.count) }

    private var shownIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: shownKey) ?? []) }
        set { defaults.set(Array(newValue), forKey: shownKey) }
    }

    /// Daha önce gösterilmemiş rastgele bir ipucu döner ve onu "gösterildi" olarak işaretler.
    func nextTip() -> LaunchTip? {
        guard !allTips.isEmpty else { return nil }
        var shown = shownIDs.intersection(Set(allTips.map(\.id)))
        var remaining = allTips.filter { !shown.contains($0.id) }
        if remaining.isEmpty {
            shown = []
            remaining = allTips
        }
        // Tur yeniden başladığında bir önceki ipucunun art arda gelmesini önle
        let last = defaults.string(forKey: lastKey)
        if remaining.count > 1, let last {
            remaining.removeAll { $0.id == last }
        }
        guard let tip = remaining.randomElement() else { return nil }
        shown.insert(tip.id)
        shownIDs = shown
        defaults.set(tip.id, forKey: lastKey)
        return tip
    }
}
