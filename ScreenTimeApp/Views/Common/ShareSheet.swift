import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let applicationActivities: [UIActivity]? = nil
    let excludedActivityTypes: [UIActivity.ActivityType]? = [
        .assignToContact,
        .saveToCameraRoll,
        .addToReadingList,
        .openInIBooks
    ]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: items,
            applicationActivities: applicationActivities
        )
        controller.excludedActivityTypes = excludedActivityTypes
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Export Data Helper
struct ExportHelper {
    static func exportReports(_ reports: [AnalysisReport], childName: String) -> URL? {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
        
        var csv = "Rapor Türü,Başlangıç,Bitiş,Toplam Dakika,Günlük Ortalama,Ortalama Oturum,Birlikte İzleme %,Uyarı Sayısı,Öneri Sayısı\n"
        
        for report in reports {
            let row = [
                report.reportType.rawValue,
                report.periodStart.formatted(date: .numeric, time: .omitted),
                report.periodEnd.formatted(date: .numeric, time: .omitted),
                "\(report.totalScreenTimeMinutes)",
                String(format: "%.1f", report.averageDailyMinutes),
                String(format: "%.1f", report.averageSessionDuration),
                "\(Int(report.coViewingRate * 100))",
                "\(report.warnings.count)",
                "\(report.recommendations.count)"
            ].joined(separator: ",")
            csv += row + "\n"
        }
        
        let fileName = "\(childName)_EkranRaporlari_\(Date().formatted(date: .numeric, time: .omitted)).csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            print("Export error: \(error)")
            return nil
        }
    }
    
    static func exportSessions(_ sessions: [ScreenSession], childName: String) -> URL? {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
        
        var csv = "Tarih,Başlangıç,Bitiş,Süre (dk),İçerik Türü,İçerik Adı,Cihaz,Bağlam,Birlikte İzleme,Risk\n"
        
        for session in sessions {
            let row = [
                session.startTime.formatted(date: .numeric, time: .omitted),
                session.startTime.formatted(date: .omitted, time: .shortened),
                session.endTime.formatted(date: .omitted, time: .shortened),
                "\(session.durationMinutes)",
                session.contentCategory.rawValue,
                session.specificContent.replacingOccurrences(of: ",", with: ";"),
                session.deviceType.rawValue,
                session.context.rawValue,
                session.coViewing ? "Evet" : "Hayır",
                session.riskLevel.rawValue
            ].joined(separator: ",")
            csv += row + "\n"
        }
        
        let fileName = "\(childName)_Izlemeler_\(Date().formatted(date: .numeric, time: .omitted)).csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            print("Export error: \(error)")
            return nil
        }
    }
}