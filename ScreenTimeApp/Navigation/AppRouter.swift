import SwiftUI

/// Sekmeler arası geçişi, seçili çocuğu ve "şu raporu aç" isteklerini taşıyan yönlendirici.
/// Bildirime dokunulduğunda da bu nesne kullanıldığı için tek bir ortak örnek vardır.
@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    enum Tab: Int {
        case home = 0, addSession = 1, reports = 2, settings = 3
    }

    struct ReportRequest: Equatable {
        let id = UUID()
        let type: AnalysisReport.ReportType
        /// ReportDetailView içindeki bölüm: 0 Özet, 1 İçerik, 2 Uyarılar, 3 Öneriler, 4 Bulgular, 5 Uyku
        let section: Int
        /// Raporu istenen çocuk (nil ise o an seçili çocuk)
        let childId: UUID?
    }

    @Published var selectedTab: Tab = .home
    @Published var reportRequest: ReportRequest?
    /// Ana sayfada seçili çocuk; İzleme Ekle ve Raporlar da bunu başlangıç olarak kullanır.
    @Published var selectedChildId: UUID?
    /// Bildirimden "ipucu" açılması istendiğinde artar.
    @Published var tipRequestCount = 0

    func openReport(_ type: AnalysisReport.ReportType, section: Int = 0, childId: UUID? = nil) {
        reportRequest = ReportRequest(type: type, section: section, childId: childId ?? selectedChildId)
        selectedTab = .reports
    }

    func go(to tab: Tab) {
        selectedTab = tab
    }

    /// Bildirime dokunulduğunda çağrılır.
    func handleNotificationRoute(_ route: String) {
        switch route {
        case "daily":
            openReport(.daily)
        case "weekly":
            openReport(.weekly)
        case "tip":
            selectedTab = .home
            tipRequestCount += 1
        default:
            selectedTab = .home
        }
    }
}
