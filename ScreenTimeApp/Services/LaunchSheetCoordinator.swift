import SwiftUI

/// Açılışta gösterilen sayfaların tek kuyruğu: tanıtım > sürüm notları > açılış ipucu.
/// Aynı anda yalnızca bir sayfa açılır; tanıtım veya sürüm notu gösterilen oturumda ipucu gösterilmez.
/// Açılış ipucu kuralı (v1.1'den): soğuk açılışta ve uygulamaya 30 dk sonra dönüldüğünde.
@MainActor
final class LaunchSheetCoordinator: ObservableObject {
    static let shared = LaunchSheetCoordinator()

    enum Item: Identifiable, Equatable {
        case whatsNew
        /// progressText: "Bilgi 3 / 150" (ipucu gösterildi sayılmadan önce hesaplanır)
        case tip(LaunchTip, progressText: String)

        var id: String {
            switch self {
            case .whatsNew: return "whatsNew"
            case .tip(let tip, _): return "tip-" + tip.id
            }
        }
    }

    enum Decision: Equatable {
        case onboarding, whatsNew, tip, noSheet
    }

    enum Keys {
        static let onboardingCompleted = "onboarding.completed.v1"
        static let whatsNewLastShown = "whatsNew.lastShownVersion"
        static let lastActive = "launchTip.lastActiveAt"
    }

    /// Uygulama bu kadar süre arka planda kaldıktan sonra dönüldüğünde yeni ipucu gösterilir.
    static let tipReturnThreshold: TimeInterval = 30 * 60

    /// fullScreenCover'a bağlanır
    @Published var showOnboarding = false
    /// Tek `.sheet(item:)` buna bağlanır
    @Published var current: Item?

    /// Bu oturumda tanıtım veya sürüm notu gösterildi mi (gösterildiyse ipucu yok)
    private(set) var shownBlockingThisSession = false
    private var didEvaluateLaunch = false
    private var backgroundedAt: Date?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Saf karar (test edilebilir)

    static func decide(onboardingCompleted: Bool, hasChildren: Bool, lastShownVersion: String?,
                       currentVersion: String, shownBlockingThisSession: Bool, tipEligible: Bool) -> Decision {
        if !onboardingCompleted && !hasChildren { return .onboarding }
        if ReleaseNotes.shouldShow(lastSeen: lastShownVersion, current: currentVersion) { return .whatsNew }
        if shownBlockingThisSession { return .noSheet }
        return tipEligible ? .tip : .noSheet
    }

    // MARK: - Olaylar

    /// Soğuk açılışta bir kez (ContentView.task). Çocuk profili olan kullanıcı tanıtımı görmüş sayılır.
    /// ageMonths: ipucu yaş filtresi (LaunchTipService.nextTip(ageMonths:)) için seçili çocuğun yaşı.
    func evaluateOnLaunch(hasChildren: Bool, ageMonths: Int?, isAnotherScreenPresented: Bool) {
        guard !didEvaluateLaunch else { return }
        didEvaluateLaunch = true

        var completed = defaults.bool(forKey: Keys.onboardingCompleted)
        if !completed && hasChildren {
            defaults.set(true, forKey: Keys.onboardingCompleted)
            completed = true
        }

        let lastActive = defaults.object(forKey: Keys.lastActive) as? Date
        let tipEligible = lastActive == nil || Date().timeIntervalSince(lastActive ?? Date()) >= Self.tipReturnThreshold

        let decision = Self.decide(onboardingCompleted: completed,
                                   hasChildren: hasChildren,
                                   lastShownVersion: defaults.string(forKey: Keys.whatsNewLastShown),
                                   currentVersion: ReleaseNotes.currentVersion,
                                   shownBlockingThisSession: shownBlockingThisSession,
                                   tipEligible: tipEligible)
        switch decision {
        case .onboarding:
            shownBlockingThisSession = true
            showOnboarding = true
        case .whatsNew:
            guard current == nil, !isAnotherScreenPresented else { return }
            shownBlockingThisSession = true
            defaults.set(ReleaseNotes.currentVersion, forKey: Keys.whatsNewLastShown)
            current = .whatsNew
        case .tip:
            showTipNow(ageMonths: ageMonths, isAnotherScreenPresented: isAnotherScreenPresented)
        case .noSheet:
            break
        }
    }

    /// scenePhase .background
    func noteBackground() {
        let now = Date()
        backgroundedAt = now
        defaults.set(now, forKey: Keys.lastActive)
    }

    /// scenePhase .active: 30 dakika kuralı (yalnızca ipucu adayı)
    func evaluateOnReturn(ageMonths: Int?, isAnotherScreenPresented: Bool) {
        defer { backgroundedAt = nil }
        guard let since = backgroundedAt,
              Date().timeIntervalSince(since) >= Self.tipReturnThreshold else { return }
        showTipNow(ageMonths: ageMonths, isAnotherScreenPresented: isAnotherScreenPresented)
    }

    /// Bildirimden "ipucu" isteği ya da açılış/dönüş kuralı. Başka sayfa açıksa yok sayılır.
    func showTipNow(ageMonths: Int?, isAnotherScreenPresented: Bool) {
        guard current == nil, !showOnboarding, !isAnotherScreenPresented else { return }
        let service = LaunchTipService.shared
        guard let tip = service.nextTip(ageMonths: ageMonths) else { return }
        let total = service.allTips.count
        let number = min(service.shownCount + 1, total)
        let progress = "Bilgi " + String(number) + " / " + String(total)
        service.markShown(tip)
        current = .tip(tip, progressText: progress)
    }

    /// Tanıtım bitti veya geçildi
    func onboardingFinished() {
        defaults.set(true, forKey: Keys.onboardingCompleted)
        defaults.set(ReleaseNotes.currentVersion, forKey: Keys.whatsNewLastShown)
        showOnboarding = false
    }

    /// Sheet kapandı
    func sheetDismissed() {
        current = nil
    }

    /// Ayarlar > "Tanıtımı yeniden göster"
    func requestOnboardingReplay() {
        current = nil
        shownBlockingThisSession = true
        showOnboarding = true
    }

    /// Ayarlar > "Neler Değişti" dışında sürüm notunu yeniden açmak için
    func showWhatsNew() {
        guard current == nil, !showOnboarding else { return }
        current = .whatsNew
    }
}
