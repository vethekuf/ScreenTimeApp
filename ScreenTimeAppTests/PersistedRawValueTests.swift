import Foundation
import SwiftData
import XCTest
@testable import ScreenTimeApp

/// Veritabanında saklanan enum değerlerinin bekçisi. Mevcut bir değer değişirse eski kayıtlar okunamaz.
/// Yeni case eklemek serbesttir; bu testler yalnızca mevcut değerlerin aynen kaldığını denetler.
@MainActor
final class PersistedRawValueTests: XCTestCase {
    private func assertContains<E: RawRepresentable & CaseIterable>(_ type: E.Type, _ snapshot: [String],
                                                                    file: StaticString = #filePath, line: UInt = #line)
    where E.RawValue == String {
        let current = Set(E.allCases.map { $0.rawValue })
        let missing = Set(snapshot).subtracting(current)
        XCTAssertTrue(missing.isEmpty, "Kaybolan değerler: \(missing.sorted())", file: file, line: line)
    }

    func test_contentCategory_rawValues_unchanged() {
        assertContains(ContentCategory.self, [
            "Serbest YouTube/İnternet", "Kontrollü YouTube Kids", "Kontrollü Netflix/Disney+",
            "Eğitim Uygulamaları", "Satranç Uygulamaları", "Bilimsel Deney Videoları",
            "Yazı/El Yazısı Uygulamaları", "Sesli Kitap/Hikaye", "TV Çizgi Film (TRT Çocuk vb.)", "Diğer"
        ])
    }

    func test_sessionContext_rawValues_unchanged() {
        assertContains(SessionContext.self, [
            "Yemek Yaparken", "Çamaşır/Ev Toparlama", "Kendi Mola/Descanso", "Duş/ Bakım",
            "Çocuk Hasta", "Çocuk Yorgun/Bitik", "Normal Rutin", "Hafta Sonu Sabah",
            "Yolculuk/Gezi", "Misafir Var", "Öfke Nöbeti/Sakinleştirme", "Diğer"
        ])
    }

    func test_deviceType_rawValues_unchanged() {
        assertContains(DeviceType.self, ["iPhone", "iPad", "Apple TV / Akıllı TV", "Diğer"])
    }

    func test_riskLevel_rawValues_unchanged() {
        assertContains(RiskLevel.self, ["Düşük", "Orta", "Yüksek", "Bilinmiyor"])
    }

    func test_reportType_rawValues_unchanged() {
        assertContains(AnalysisReport.ReportType.self, ["Günlük", "3 Günlük", "7 Günlük (Haftalık)", "15 Günlük", "Aylık"])
    }

    func test_evidenceLevel_rawValues_unchanged() {
        assertContains(AcademicFinding.EvidenceLevel.self, [
            "Güçlü (RCT/Meta-analiz)", "Orta (Kohort/Kesitsel)",
            "Zayıf (Uzman Görüşü/Küçük Örneklem)", "Kuramsal/Mekanistik"
        ])
    }

    func test_contentFlag_rawValues_unchanged() {
        assertContains(ContentRating.ContentFlag.self, [
            "Şiddet/Korku", "Hızlı Tempo/Kesme", "Ticari İçerik/Unboxing", "Uygunsuz Dil",
            "Korkutucu Maske/Karakter", "Ebeveynden Ayrılma Teması",
            "Bağımlılık Tasarımı (Otomatik Oynatma)", "Düşük Eğitsel Değer",
            "AI Üretilmiş İçerik", "Uygunsuz Reklamlar"
        ])
    }

    // MARK: - v1.2 ile gelen, saklanan yeni değerler

    func test_screenFreeCategory_rawValues_matchCatalog() {
        assertContains(ScreenFreeCategory.self, [
            "hareket_acik_hava", "dil_kitap", "yaraticilik_sanat", "zihin_problem",
            "aile_sosyal", "gunluk_beceri", "dinlenme", "diger"
        ])
    }

    func test_developmentArea_rawValues_matchCatalog() {
        assertContains(DevelopmentArea.self, ["hareket", "dil", "sosyal", "yaraticilik", "zihin", "gunluk"])
    }

    func test_contextTypes_rawValues_unchanged() {
        assertContains(ScreenPlace.self, ["home", "school", "car", "restaurant", "visit", "waitingRoom", "outdoors", "other"])
        assertContains(ScreenReason.self, ["calming", "occupying", "learning", "reward", "familyTime",
                                           "ownChoice", "homework", "videoCall", "socialContact", "other"])
        assertContains(ActivityCompanion.self, ["alone", "parent", "sibling", "grandparent", "friend", "teacher", "team"])
    }
}
