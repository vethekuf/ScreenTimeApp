import UIKit
import SwiftUI

/// Raporu çok sayfalı A4 PDF olarak çizer (UIGraphicsPDFRenderer + NSAttributedString, manuel sayfalama).
/// PDF her zaman açık renklerle çizilir (karanlık moddan etkilenmez). Dosya geçici klasöre yazılır.
enum ReportPDFRenderer {
    private static let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
    private static let margin: CGFloat = 40
    private static let footerHeight: CGFloat = 24

    /// PDF dosyasını oluşturur; başarısızsa nil.
    @MainActor
    static func makePDF(report: AnalysisReport, child: ChildProfile?, hideName: Bool = false) -> URL? {
        let data = renderData(report: report, child: child, hideName: hideName)
        guard !data.isEmpty else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(report: report, child: child, hideName: hideName))
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// "Ekran_Raporu_<ad>_<yyyy-MM-dd>.pdf" (ad ASCII'ye indirgenir; / ve : temizlenir)
    static func fileName(report: AnalysisReport, child: ChildProfile?, hideName: Bool) -> String {
        let rawName = (hideName || child == nil) ? "Cocuk" : (child?.name ?? "Cocuk")
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let date = formatter.string(from: report.periodEnd)
        return "Ekran_Raporu_" + sanitize(rawName) + "_" + date + ".pdf"
    }

    static func sanitize(_ text: String) -> String {
        let folded = text.folding(options: [.diacriticInsensitive], locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: "ı", with: "i")
        var result = ""
        for scalar in folded.unicodeScalars {
            if (scalar.value >= 48 && scalar.value <= 57) || (scalar.value >= 65 && scalar.value <= 90) || (scalar.value >= 97 && scalar.value <= 122) {
                result.unicodeScalars.append(scalar)
            } else if scalar == " " || scalar == "-" || scalar == "_" {
                result.append("_")
            }
        }
        let trimmed = result.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        return trimmed.isEmpty ? "Cocuk" : String(trimmed.prefix(40))
    }

    // MARK: - Çizim

    @MainActor
    static func renderData(report: AnalysisReport, child: ChildProfile?, hideName: Bool) -> Data {
        let blocks = makeBlocks(report: report, child: child, hideName: hideName)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "Ekran Raporu",
            kCGPDFContextCreator as String: "ScreenTime Analiz"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        let contentWidth = pageRect.width - margin * 2
        let bottomLimit = pageRect.height - margin - footerHeight

        return renderer.pdfData { context in
            var pageNumber = 1
            var y = margin
            context.beginPage()
            drawFooter(pageNumber: pageNumber)

            for block in blocks {
                switch block {
                case .text(let text):
                    let height = ceil(text.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                                                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                        context: nil).height)
                    if y + height > bottomLimit && y > margin {
                        context.beginPage()
                        pageNumber += 1
                        drawFooter(pageNumber: pageNumber)
                        y = margin
                    }
                    // Tek blok bir sayfadan uzunsa sayfa sınırında kırpılır (uzun metinler zaten bölünmüş gelir)
                    let drawHeight = min(height, bottomLimit - y)
                    text.draw(with: CGRect(x: margin, y: y, width: contentWidth, height: drawHeight),
                              options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                    y += drawHeight + 6
                case .bar(let label, let value, let fraction, let color):
                    let rowHeight: CGFloat = 26
                    if y + rowHeight > bottomLimit {
                        context.beginPage()
                        pageNumber += 1
                        drawFooter(pageNumber: pageNumber)
                        y = margin
                    }
                    drawBar(label: label, value: value, fraction: fraction, color: color, y: y, width: contentWidth)
                    y += rowHeight
                case .spacer(let height):
                    y += height
                }
            }
        }
    }

    private enum Block {
        case text(NSAttributedString)
        case bar(label: String, value: String, fraction: CGFloat, color: UIColor)
        case spacer(CGFloat)
    }

    private static func drawFooter(pageNumber: Int) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 8),
            .foregroundColor: UIColor.darkGray
        ]
        let text = NSAttributedString(string: "ScreenTime Analiz · Ebeveyn kayıtlarına dayanır; tıbbi değerlendirme yerine geçmez. · Sayfa " + String(pageNumber),
                                      attributes: attributes)
        text.draw(in: CGRect(x: margin, y: pageRect.height - margin, width: pageRect.width - margin * 2, height: footerHeight))
    }

    private static func drawBar(label: String, value: String, fraction: CGFloat, color: UIColor, y: CGFloat, width: CGFloat) {
        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.black
        ]
        let labelWidth: CGFloat = 130
        let valueWidth: CGFloat = 80
        NSAttributedString(string: label, attributes: labelAttributes)
            .draw(in: CGRect(x: margin, y: y + 4, width: labelWidth, height: 16))
        let barX = margin + labelWidth + 6
        let barWidth = max(0, width - labelWidth - valueWidth - 12)
        let track = UIBezierPath(roundedRect: CGRect(x: barX, y: y + 6, width: barWidth, height: 10), cornerRadius: 5)
        UIColor(white: 0.9, alpha: 1).setFill()
        track.fill()
        let clamped = max(0, min(1, fraction))
        if clamped > 0 {
            let fill = UIBezierPath(roundedRect: CGRect(x: barX, y: y + 6, width: max(6, barWidth * clamped), height: 10), cornerRadius: 5)
            color.setFill()
            fill.fill()
        }
        NSAttributedString(string: value, attributes: labelAttributes)
            .draw(in: CGRect(x: barX + barWidth + 6, y: y + 4, width: valueWidth, height: 16))
    }

    // MARK: - İçerik blokları

    private static func attributed(_ string: String, size: CGFloat, weight: UIFont.Weight = .regular,
                                   color: UIColor = .black) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineSpacing = 2
        return NSAttributedString(string: string, attributes: [
            .font: UIFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ])
    }

    private static func heading(_ string: String) -> Block {
        .text(attributed(string, size: 14, weight: .semibold))
    }

    private static func body(_ string: String) -> Block {
        .text(attributed(string, size: 10.5))
    }

    private static func note(_ string: String) -> Block {
        .text(attributed(string, size: 9, color: .darkGray))
    }

    @MainActor
    private static func makeBlocks(report: AnalysisReport, child: ChildProfile?, hideName: Bool) -> [Block] {
        let extras = report.extras
        let hasExtras = report.extrasJSON != nil
        var blocks: [Block] = []
        let name = ReportGenerator.displayName(child: child, hideName: hideName)
        let df = DateFormatter()
        df.locale = Locale(identifier: "tr_TR")
        df.dateStyle = .medium

        blocks.append(.text(attributed(name + " · " + report.reportType.displayTitle + " Ekran Raporu", size: 20, weight: .bold)))
        blocks.append(body("Dönem: " + df.string(from: report.periodStart) + " – " + df.string(from: report.periodEnd)))
        blocks.append(.spacer(8))

        // Özet
        blocks.append(heading("Özet"))
        var summary: [String] = []
        summary.append("Toplam ekran: " + DaySummaryService.formatDuration(report.totalScreenTimeMinutes))
        summary.append("Günlük ortalama ekran: " + DaySummaryService.formatDuration(Int(report.averageDailyMinutes.rounded())))
        if hasExtras {
            summary.append("Ekransız etkinlik: " + DaySummaryService.formatDuration(extras.screenFreeMinutes) + " (" + String(extras.screenFreeActivityCount) + " etkinlik)")
            summary.append("Ekransız gün: " + String(extras.screenFreeDayCount))
            if extras.periodDayCount > 1 {
                summary.append("Kayıtlı gün: " + String(extras.recordedDayCount) + " / " + String(extras.periodDayCount))
            }
        }
        summary.append("İzleme sayısı: " + String(report.sessionCount) + " · Birlikte izleme: %" + String(Int((report.coViewingRate * 100).rounded())))
        blocks.append(body(summary.joined(separator: "\n")))
        if hasExtras && extras.periodDayCount > 1 && extras.recordedDayCount < extras.periodDayCount {
            blocks.append(note(String(extras.periodDayCount) + " günün " + String(extras.recordedDayCount) + "'inde kayıt var; ortalamalar bu günlere göre hesaplandı."))
        }

        // Karşılaştırma
        if hasExtras, let prev = extras.previousScreenMinutes {
            blocks.append(.spacer(6))
            blocks.append(heading("Önceki Döneme Göre"))
            var lines = ["Toplam ekran: " + DaySummaryService.formatDuration(report.totalScreenTimeMinutes) + " (önceki: " + DaySummaryService.formatDuration(prev) + ")"]
            if let prevFree = extras.previousScreenFreeMinutes {
                lines.append("Ekransız etkinlik: " + DaySummaryService.formatDuration(extras.screenFreeMinutes) + " (önceki: " + DaySummaryService.formatDuration(prevFree) + ")")
            }
            blocks.append(body(lines.joined(separator: "\n")))
        }

        // Gelişim dengesi
        if hasExtras && extras.developmentBalance.values.contains(where: { $0 > 0 }) {
            blocks.append(.spacer(6))
            blocks.append(heading("Ekran Dışı Dünya: Gelişim Alanları"))
            let maxValue = max(1, extras.developmentBalance.values.max() ?? 1)
            for area in DevelopmentArea.allCases {
                let minutes = extras.developmentBalance[area.rawValue] ?? 0
                blocks.append(.bar(label: area.title, value: DaySummaryService.formatDuration(minutes),
                                   fraction: CGFloat(minutes) / CGFloat(maxValue), color: UIColor(area.color)))
            }
            if !extras.balanceSuggestion.isEmpty {
                blocks.append(body("Öneri: " + extras.balanceSuggestion))
            }
            blocks.append(note("Yalnız kaydedilen ekransız etkinliklerden hesaplanır; bir etkinlik birden çok alana sayılabilir."))
        }

        // İçerik dağılımı
        if !report.contentBreakdown.isEmpty {
            blocks.append(.spacer(6))
            blocks.append(heading("İçerik Dağılımı"))
            let total = max(1, report.totalScreenTimeMinutes)
            for (category, minutes) in report.contentBreakdown.sorted(by: { $0.value > $1.value }) {
                blocks.append(.bar(label: category, value: DaySummaryService.formatDuration(minutes),
                                   fraction: CGFloat(minutes) / CGFloat(total), color: .systemBlue))
            }
        }

        // Bağlam
        if hasExtras && (!extras.placeMinutes.isEmpty || !extras.reasonCounts.isEmpty || extras.mealSessionCount > 0 || extras.nearBedtimeSessionCount > 0) {
            blocks.append(.spacer(6))
            blocks.append(heading("Nerede ve Neden"))
            var lines: [String] = []
            for (raw, minutes) in extras.placeMinutes.sorted(by: { $0.value > $1.value }) {
                lines.append("• " + (ScreenPlace(rawValue: raw)?.title ?? raw) + ": " + DaySummaryService.formatDuration(minutes))
            }
            for (raw, count) in extras.reasonCounts.sorted(by: { $0.value > $1.value }) {
                lines.append("• " + (ScreenReason(rawValue: raw)?.title ?? raw) + ": " + String(count) + " kayıt")
            }
            if extras.mealSessionCount > 0 { lines.append("• Yemek sırasında: " + String(extras.mealSessionCount) + " kayıt") }
            if extras.nearBedtimeSessionCount > 0 { lines.append("• Yatmadan önce: " + String(extras.nearBedtimeSessionCount) + " kayıt") }
            blocks.append(body(lines.joined(separator: "\n")))
        }

        // Yatış
        if let sleep = report.sleepCorrelation {
            blocks.append(.spacer(6))
            blocks.append(heading("Yatış Saati ve Ekran"))
            blocks.append(body(sleep.correlation + ". " + sleep.notes))
        }

        // Uyarılar
        if !report.warnings.isEmpty {
            blocks.append(.spacer(6))
            blocks.append(heading("Dikkat Edilecekler"))
            for warning in report.warnings.prefix(6) {
                blocks.append(body("• " + warning.title + ": " + warning.message + "\n  Ne yapabilirsiniz: " + warning.suggestedAction))
                blocks.append(note("  Kaynak: " + warning.academicBasis))
            }
        }

        // Öneriler
        if !report.recommendations.isEmpty {
            blocks.append(.spacer(6))
            blocks.append(heading("Öneriler"))
            for rec in report.recommendations.prefix(6) {
                var text = "• " + rec.title + ": " + rec.description
                for item in rec.actionItems { text += "\n   – " + item }
                blocks.append(body(text))
            }
        }

        // Kaynaklar
        var sources: [String] = []
        for insight in report.academicInsights where !insight.citation.isEmpty {
            if !sources.contains(insight.citation) { sources.append(insight.citation) }
        }
        for warning in report.warnings where !warning.academicBasis.isEmpty {
            if !sources.contains(warning.academicBasis) { sources.append(warning.academicBasis) }
        }
        if !sources.isEmpty {
            blocks.append(.spacer(6))
            blocks.append(heading("Kaynaklar"))
            for source in sources.prefix(12) {
                blocks.append(note("• " + source))
            }
        }

        blocks.append(.spacer(10))
        blocks.append(note("Bu rapor ebeveynin girdiği kayıtlara dayanır; tıbbi değerlendirme yerine geçmez. Araştırmaların çoğu ilişki gösterir; her çocukta aynı sonucu beklemek doğru değildir."))
        return blocks
    }
}
