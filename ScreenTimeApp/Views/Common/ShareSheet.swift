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
    /// Dosya adında kullanılacak tarih (eğik çizgi içermez)
    static var fileDateStamp: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    /// CSV hücresi için güvenli metin
    static func csvField(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    /// Tüm çocukların izleme kayıtlarını tek CSV dosyasına yazar
    static func exportAllSessions(_ sessions: [ScreenSession], childNames: [UUID: String]) -> URL? {
        var csv = "\u{FEFF}Çocuk;Tarih;Başlangıç;Bitiş;Süre (dk);İçerik Türü;İçerik Adı;Cihaz;Durum;Birlikte İzleme;Risk;Not\n"
        for session in sessions.sorted(by: { $0.startTime < $1.startTime }) {
            let row = [
                csvField(childNames[session.childId] ?? "-"),
                session.startTime.formatted(date: .numeric, time: .omitted),
                session.startTime.formatted(date: .omitted, time: .shortened),
                session.endTime.formatted(date: .omitted, time: .shortened),
                "\(session.durationMinutes)",
                csvField(session.contentCategory.shortName),
                csvField(session.specificContent),
                csvField(session.deviceType.displayName),
                csvField(session.context.displayName),
                session.coViewing ? "Evet" : "Hayır",
                session.riskLevel.rawValue,
                csvField(session.parentNotes)
            ].joined(separator: ";")
            csv += row + "\n"
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("EkranSuresi_Kayitlar_\(fileDateStamp).csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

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
        
        let fileName = "\(childName)_EkranRaporlari_\(fileDateStamp).csv"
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
                session.contentCategory.shortName,
                session.specificContent.replacingOccurrences(of: ",", with: ";"),
                session.deviceType.displayName,
                session.context.displayName,
                session.coViewing ? "Evet" : "Hayır",
                session.riskLevel.rawValue
            ].joined(separator: ",")
            csv += row + "\n"
        }
        
        let fileName = "\(childName)_Izlemeler_\(fileDateStamp).csv"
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