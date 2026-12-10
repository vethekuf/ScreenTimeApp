import SwiftUI

/// Sekmeler arası geçişi ve "şu raporu aç" isteklerini taşıyan basit yönlendirici.
@MainActor
final class AppRouter: ObservableObject {
    enum Tab: Int {
        case home = 0, addSession = 1, reports = 2, settings = 3
    }

    struct ReportRequest: Equatable {
        let id = UUID()
        let type: AnalysisReport.ReportType
        /// ReportDetailView içindeki bölüm: 0 Özet, 1 İçerik, 2 Uyarılar, 3 Öneriler, 4 Bulgular, 5 Uyku
        let section: Int
    }

    @Published var selectedTab: Tab = .home
    @Published var reportRequest: ReportRequest?

    func openReport(_ type: AnalysisReport.ReportType, section: Int = 0) {
        reportRequest = ReportRequest(type: type, section: section)
        selectedTab = .reports
    }

    func go(to tab: Tab) {
        selectedTab = tab
    }
}
