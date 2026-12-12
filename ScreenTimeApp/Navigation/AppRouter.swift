import SwiftUI

/// Sekmeler arası geçişi, seçili çocuğu ve "şu raporu aç" isteklerini taşıyan yönlendirici.
/// Bildirime dokunulduğunda da bu nesne kullanıldığı için tek bir ortak örnek vardır.
@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    /// Sekmeler. Değerler saklanmaz; case adları kodun her yerinde kullanılır, değiştirmeyin.
    enum Tab: Int {
        case home = 0, addSession = 1, reports = 2, family = 3, settings = 4
    }

    struct ReportRequest: Equatable {
        let id = UUID()
        let type: AnalysisReport.ReportType
        /// ReportDetailView içindeki bölüm: 0 Özet, 1 İçerik, 2 Uyarılar, 3 Öneriler, 4 Bulgular, 5 Uyku
        let section: Int
        /// Raporu istenen çocuk (nil ise o an seçili çocuk)
        let childId: UUID?
    }

    /// Kayıt Ekle sekmesinin modu (RecordEntryView bunu bağlar)
    enum RecordMode: String {
        case screen, screenFree
    }

    /// Bugün ekranının (DashboardView) yerine getireceği istekler. TEK tüketici: DashboardView.
    enum PendingAction: Equatable {
        case addScreenFree(childId: UUID?)
        case startTimer(childId: UUID?)
        case repeatLastSession(childId: UUID?)
    }

    /// Aile sekmesinde açılacak alt sayfa. TEK tüketici: FamilyTabView.
    enum FamilyDestination: Hashable {
        case mediaPlan
        case weeklyStory(childId: UUID?)
        case badges(childId: UUID?)
        case tips
        case deviceGuide
    }

    /// "Ekransız gün olarak işaretle" isteği (bildirim eylemi vb.). TEK tüketici: ContentView.
    struct ScreenFreeMarkRequest: Equatable, Identifiable {
        let id: UUID
        /// Boş = seçili çocuk
        let childIds: [UUID]

        init(childIds: [UUID]) {
            self.id = UUID()
            self.childIds = childIds
        }
    }

    @Published var selectedTab: Tab = .home
    @Published var reportRequest: ReportRequest?
    /// Ana sayfada seçili çocuk; Kayıt Ekle ve Raporlar da bunu başlangıç olarak kullanır.
    @Published var selectedChildId: UUID?
    /// Bildirimden "ipucu" açılması istendiğinde artar.
    @Published var tipRequestCount = 0
    /// Uygulama açılışında son kullanılan tür ("record.lastMode") ile başlar; sonradan gelen
    /// bildirim / ekran istekleri (openRecordEntry) bunun üzerine yazar, tersi olmaz.
    @Published var recordMode: RecordMode = AppRouter.savedRecordMode()

    static let lastRecordModeKey = "record.lastMode"

    private static func savedRecordMode() -> RecordMode {
        guard let raw = UserDefaults.standard.string(forKey: lastRecordModeKey),
              let mode = RecordMode(rawValue: raw) else { return .screen }
        return mode
    }
    @Published var pendingAction: PendingAction?
    @Published var familyDestination: FamilyDestination?
    @Published var screenFreeMarkRequest: ScreenFreeMarkRequest?

    func openReport(_ type: AnalysisReport.ReportType, section: Int = 0, childId: UUID? = nil) {
        reportRequest = ReportRequest(type: type, section: section, childId: childId ?? selectedChildId)
        selectedTab = .reports
    }

    func go(to tab: Tab) {
        selectedTab = tab
    }

    /// Bugün sekmesine geçer ve isteği bırakır.
    func perform(_ action: PendingAction) {
        pendingAction = action
        selectedTab = .home
    }

    /// Tüketici çağırır; isteği alır ve temizler.
    func takePendingAction() -> PendingAction? {
        let action = pendingAction
        pendingAction = nil
        return action
    }

    /// Kayıt Ekle sekmesini istenen modda açar.
    func openRecordEntry(_ mode: RecordMode) {
        recordMode = mode
        selectedTab = .addSession
    }

    /// Aile sekmesini (isteğe bağlı bir alt sayfayla) açar.
    func openFamily(_ destination: FamilyDestination?) {
        familyDestination = destination
        selectedTab = .family
    }

    /// Bugün sekmesine geçer ve verilen çocukları (boşsa seçili çocuğu) bugün için ekransız gün olarak işaretletir.
    func requestMarkScreenFreeToday(childIds: [UUID]) {
        selectedTab = .home
        screenFreeMarkRequest = ScreenFreeMarkRequest(childIds: childIds)
    }

    /// Bildirime dokunulduğunda çağrılır.
    func handleNotificationRoute(_ route: String) {
        switch route {
        case NotificationID.Route.daily:
            openReport(.daily)
        case NotificationID.Route.weekly:
            openReport(.weekly)
        case NotificationID.Route.tip:
            selectedTab = .home
            tipRequestCount += 1
        case NotificationID.Route.mediaPlan:
            openFamily(.mediaPlan)
        default:
            selectedTab = .home
        }
    }

    /// Bildirim eylem düğmesine basıldığında çağrılır.
    func handleNotificationAction(_ actionIdentifier: String, route: String, childIds: [UUID]) {
        switch actionIdentifier {
        case NotificationID.Action.markScreenFree:
            requestMarkScreenFreeToday(childIds: childIds)
        case NotificationID.Action.addRecord:
            if let first = childIds.first { selectedChildId = first }
            openRecordEntry(.screen)
        default:
            handleNotificationRoute(route)
        }
    }
}
