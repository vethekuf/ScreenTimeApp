import SwiftUI
import SwiftData

/// Rapor ayrıntısı. İki kip:
/// - `.preview`: oluşturulan rapor henüz kaydedilmemiştir; altta "Raporu Kaydet" düğmesi.
/// - `.saved`: kayıtlı rapor; araç çubuğu menüsünde "Raporu Sil" (onaydan sonra sayfa kapanır,
///   silmeyi çağıran taraf sayfa tamamen kapandıktan sonra yapar).
struct ReportDetailView: View {
    enum Mode { case preview, saved }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \AnalysisReport.generatedAt, order: .reverse) private var savedReports: [AnalysisReport]

    private let report: AnalysisReport
    private let child: ChildProfile?
    private let mode: Mode
    private let onSave: ((AnalysisReport) -> Void)?
    private let onDeleteRequest: ((AnalysisReport) -> Void)?

    @State private var selectedSection: Int
    @State private var isSaved = false
    @State private var showDuplicateDialog = false
    @State private var showDeleteDialog = false
    @State private var showShareOptions = false
    @State private var saveError: String?
    @State private var toast: UndoToastData?

    /// 0 Özet, 1 Denge, 2 Öneriler, 3 Ayrıntılar
    static let sectionTitles = ["Özet", "Denge", "Öneriler", "Ayrıntılar"]

    init(report: AnalysisReport, child: ChildProfile?, mode: Mode, initialSection: Int = 0,
         onSave: ((AnalysisReport) -> Void)? = nil,
         onDeleteRequest: ((AnalysisReport) -> Void)? = nil) {
        self.report = report
        self.child = child
        self.mode = mode
        self.onSave = onSave
        self.onDeleteRequest = onDeleteRequest
        let safeSection = min(max(0, initialSection), ReportDetailView.sectionTitles.count - 1)
        _selectedSection = State(initialValue: safeSection)
    }

    /// AppRouter.ReportRequest'teki eski bölüm numaralarını (0 Özet, 1 İçerik, 2 Uyarılar,
    /// 3 Öneriler, 4 Bulgular, 5 Uyku) yeni dört bölüme çevirir.
    static func section(forLegacyIndex index: Int) -> Int {
        switch index {
        case 3: return 2
        case 1, 4, 5: return 3
        default: return 0
        }
    }

    private var isPreview: Bool { mode == .preview && !isSaved }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ReportDetailHeader(report: report, child: child, isPreview: isPreview)

                    Picker("Bölüm", selection: $selectedSection) {
                        ForEach(ReportDetailView.sectionTitles.indices, id: \.self) { index in
                            Text(ReportDetailView.sectionTitles[index]).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    sectionContent
                        .padding(.horizontal)
                }
                .padding(.bottom, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Rapor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .safeAreaInset(edge: .bottom) { saveBar }
            .overlay(alignment: .bottom) {
                UndoToast(data: $toast) {}
            }
            .sheet(isPresented: $showShareOptions) {
                ReportShareOptionsView(report: report, child: child)
            }
            .confirmationDialog("Bu dönem için bugün kaydedilmiş bir rapor var.", isPresented: $showDuplicateDialog,
                                titleVisibility: .visible) {
                Button("Yenisiyle Değiştir", role: .destructive) { save(replacingExisting: true) }
                Button("İkisini de Sakla") { save(replacingExisting: false) }
                Button("Vazgeç", role: .cancel) {}
            }
            .confirmationDialog("Bu rapor silinsin mi?", isPresented: $showDeleteDialog, titleVisibility: .visible) {
                Button("Raporu Sil", role: .destructive) {
                    onDeleteRequest?(report)
                    dismiss()
                }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Kayıtlı rapor silinir; ekran ve etkinlik kayıtlarınız etkilenmez.")
            }
            .alert("Rapor kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case 1:
            ReportCard {
                DevelopmentBalanceSection(report: report, onAddScreenFree: hasExtras ? addScreenFree : nil)
                if !hasExtras {
                    Text("Bu rapor önceki bir sürümde kaydedildi; ekransız etkinlik bilgisi içermez.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        case 2:
            ReportRecommendationsSection(report: report)
        case 3:
            ReportDetailsSection(report: report)
        default:
            ReportSummarySection(report: report)
        }
    }

    private var hasExtras: Bool { report.extrasJSON != nil }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Kapat") { dismiss() }
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button {
                    showShareOptions = true
                } label: {
                    Label("Paylaş (PDF / Metin)", systemImage: "square.and.arrow.up")
                }
                if mode == .saved {
                    Button(role: .destructive) {
                        // Menü kapanma animasyonu bitsin, sonra onay diyaloğu
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showDeleteDialog = true }
                    } label: {
                        Label("Raporu Sil", systemImage: "trash")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Rapor seçenekleri")
        }
    }

    @ViewBuilder
    private var saveBar: some View {
        if mode == .preview {
            VStack(spacing: 0) {
                Divider()
                Button {
                    requestSave()
                } label: {
                    Label(isSaved ? "Kaydedildi ✓" : "Raporu Kaydet",
                          systemImage: isSaved ? "checkmark.circle.fill" : "square.and.arrow.down")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isSaved)
                .padding()
            }
            .background(.bar)
        }
    }

    // MARK: - Kaydet

    /// Aynı çocuk + aynı dönem türü için bugün kaydedilmiş raporlar
    private var sameDayReports: [AnalysisReport] {
        let calendar = Calendar.current
        let childId = report.childId
        let type = report.reportType
        let ownId = report.id
        return savedReports.filter { saved in
            saved.id != ownId && saved.childId == childId && saved.reportType == type
                && calendar.isDateInToday(saved.generatedAt)
        }
    }

    private func requestSave() {
        guard !isSaved, !report.isPersisted else {
            isSaved = true
            return
        }
        if sameDayReports.isEmpty {
            save(replacingExisting: false)
        } else {
            showDuplicateDialog = true
        }
    }

    private func save(replacingExisting: Bool) {
        guard !isSaved else { return }
        if replacingExisting {
            for old in sameDayReports {
                modelContext.delete(old)
            }
        }
        modelContext.insert(report)
        do {
            try modelContext.save()
            isSaved = true
            toast = UndoToastData(message: "Rapor kaydedildi. Raporlar › Kaydedilmiş Raporlar'da bulabilirsiniz.", undoTitle: nil)
            onSave?(report)
        } catch {
            modelContext.rollback()
            saveError = error.localizedDescription
        }
    }

    private func addScreenFree() {
        AppRouter.shared.openRecordEntry(.screenFree)
        dismiss()
    }
}

// MARK: - Başlık

private struct ReportDetailHeader: View {
    let report: AnalysisReport
    let child: ChildProfile?
    let isPreview: Bool

    private var extras: ReportExtras { report.extras }
    private var hasExtras: Bool { report.extrasJSON != nil }

    private var titleText: String {
        let name = child?.name ?? "Çocuk"
        return name + " · " + report.reportType.title
    }

    private var periodText: String {
        let start = report.periodStart.formatted(.dateTime.day().month(.abbreviated))
        let end = report.periodEnd.formatted(.dateTime.day().month(.abbreviated).year())
        if report.reportType == .daily { return end }
        return start + " – " + end
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(titleText)
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text(periodText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                statusLabel
            }

            if hasExtras && extras.periodDayCount > 1 && extras.recordedDayCount < extras.periodDayCount {
                Label(String(extras.periodDayCount) + " günün " + String(extras.recordedDayCount)
                      + "'inde kayıt var; ortalamalar bu günlere göre hesaplandı.", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ReportMetricsGrid(report: report)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
    }

    @ViewBuilder
    private var statusLabel: some View {
        if isPreview {
            Label("Önizleme · henüz kaydedilmedi", systemImage: "doc.badge.clock")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.orange)
        } else {
            Label("Kaydedildi: " + report.generatedAt.formatted(date: .abbreviated, time: .shortened),
                  systemImage: "checkmark.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct ReportMetric: Identifiable {
    let id: String
    let title: String
    let value: String
    let icon: String
    let color: Color
}

private struct ReportMetricsGrid: View {
    let report: AnalysisReport

    private var metrics: [ReportMetric] {
        let extras = report.extras
        let average = Int(report.averageDailyMinutes.rounded())
        let coViewing = Int((report.coViewingRate * 100).rounded())
        var list: [ReportMetric] = [
            ReportMetric(id: "avg", title: report.reportType == .daily ? "Bugün ekran" : "Günlük ort. ekran",
                         value: DaySummaryService.formatDuration(report.reportType == .daily ? report.totalScreenTimeMinutes : average),
                         icon: "iphone", color: .blue)
        ]
        if report.extrasJSON != nil {
            list.append(ReportMetric(id: "free", title: "Ekransız etkinlik",
                                     value: DaySummaryService.formatDuration(extras.screenFreeMinutes),
                                     icon: "leaf.fill", color: .green))
        } else {
            list.append(ReportMetric(id: "total", title: "Toplam ekran",
                                     value: DaySummaryService.formatDuration(report.totalScreenTimeMinutes),
                                     icon: "clock", color: .orange))
        }
        list.append(ReportMetric(id: "co", title: "Birlikte izleme", value: "%" + String(coViewing),
                                 icon: "person.2.fill", color: .teal))
        if report.extrasJSON != nil {
            list.append(ReportMetric(id: "days", title: "Ekransız gün", value: String(extras.screenFreeDayCount),
                                     icon: "sun.max.fill", color: .mint))
        } else {
            list.append(ReportMetric(id: "count", title: "İzleme", value: String(report.sessionCount),
                                     icon: "film.stack", color: .purple))
        }
        return list
    }

    var body: some View {
        let items = metrics
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ForEach(items) { ReportMetricTile(metric: $0) }
            }
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    ForEach(items.prefix(2)) { ReportMetricTile(metric: $0) }
                }
                GridRow {
                    ForEach(items.dropFirst(2)) { ReportMetricTile(metric: $0) }
                }
            }
        }
    }
}

private struct ReportMetricTile: View {
    let metric: ReportMetric

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: metric.icon)
                .font(.title3)
                .foregroundStyle(metric.color)
                .accessibilityHidden(true)
            Text(metric.value)
                .font(.headline)
                .fixedSize()
            Text(metric.title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Ortak kart

private struct ReportCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Özet

private struct ReportSummarySection: View {
    let report: AnalysisReport

    private var extras: ReportExtras { report.extras }
    private var hasExtras: Bool { report.extrasJSON != nil }

    private var headline: String {
        let isDaily = report.reportType == .daily
        if hasExtras && report.totalScreenTimeMinutes == 0 && (extras.screenFreeDayCount > 0 || extras.screenFreeActivityCount > 0) {
            if isDaily { return "Bugün ekransız bir gün 🌱" }
            if extras.screenFreeDayCount > 0 {
                return "Bu dönemde " + String(extras.screenFreeDayCount) + " ekransız gün 🌱"
            }
            return "Bu dönemde ekran kaydı yok 🌱"
        }
        var parts: [String] = []
        if hasExtras && extras.screenFreeMinutes > 0 {
            parts.append(DaySummaryService.formatDuration(extras.screenFreeMinutes) + " ekransız etkinlik")
        }
        parts.append(DaySummaryService.formatDuration(report.totalScreenTimeMinutes) + " ekran")
        return parts.joined(separator: ", ")
    }

    var body: some View {
        VStack(spacing: 12) {
            ReportCard {
                Text(headline)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if hasExtras && extras.screenFreeDayCount > 0 && report.reportType != .daily {
                    Label(String(extras.screenFreeDayCount) + " ekransız gün", systemImage: "sun.max.fill")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                }
                if hasExtras && !extras.balanceSuggestion.isEmpty {
                    Label(extras.balanceSuggestion, systemImage: "lightbulb.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            let comparison = ReportComparisonCard(report: report)
            if comparison.hasData {
                ReportCard { comparison }
            }

            if !report.warnings.isEmpty {
                ReportCard {
                    Text("Dikkat edilecekler")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(report.warnings.prefix(2).enumerated()), id: \.offset) { item in
                        ReportWarningRow(warning: item.element, compact: true)
                        if item.offset == 0 && report.warnings.count > 1 { Divider() }
                    }
                    if report.warnings.count > 2 {
                        Text("Tüm uyarılar Ayrıntılar bölümünde.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let sleep = report.sleepCorrelation {
                ReportCard {
                    Label(sleep.correlation, systemImage: "moon.zzz.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(sleep.screenTimeBeforeBedMinutes > 0 ? Color.orange : Color.green)
                }
            }
        }
    }
}

// MARK: - Öneriler

private struct ReportRecommendationsSection: View {
    let report: AnalysisReport

    var body: some View {
        if report.recommendations.isEmpty && report.academicInsights.isEmpty {
            ReportCard {
                Label("Bu dönem için özel bir öneri yok.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Kayıt ekledikçe öneriler burada görünür.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else {
            VStack(spacing: 12) {
                ForEach(Array(report.recommendations.enumerated()), id: \.offset) { item in
                    ReportCard {
                        ReportRecommendationRow(recommendation: item.element)
                    }
                }
                ForEach(Array(report.academicInsights.prefix(3).enumerated()), id: \.offset) { item in
                    ReportCard {
                        InsightRowView(insight: item.element)
                    }
                }
            }
        }
    }
}

private struct ReportRecommendationRow: View {
    let recommendation: Recommendation

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(recommendation.title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(recommendation.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !recommendation.actionItems.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Bugün ne yapabilirsiniz?", systemImage: "lightbulb.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    ForEach(recommendation.actionItems.prefix(3), id: \.self) { item in
                        Text("• " + item)
                            .font(.subheadline)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            if let citation = recommendation.citation, !citation.isEmpty {
                Label("Kaynak: " + citation, systemImage: "books.vertical")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Bilimsel bulgu satırı: üç seviyeli kanıt etiketi ile.
struct InsightRowView: View {
    let insight: AcademicInsight

    init(insight: AcademicInsight) {
        self.insight = insight
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(insight.title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(insight.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !insight.actionableAdvice.isEmpty {
                Label(insight.actionableAdvice, systemImage: "lightbulb")
                    .font(.subheadline)
                    .foregroundStyle(.blue)
            }
            EvidenceSourceView(tier: InsightRowView.tier(for: insight), source: insight.citation)
        }
    }

    /// Kurum kılavuzlarına dayanan bulgular "Uzman önerisi"; diğerleri kanıt düzeyine göre.
    static func tier(for insight: AcademicInsight) -> EvidenceTier {
        let c = insight.citation.lowercased(with: Locale(identifier: "tr_TR"))
        let onlyGuidelines = AcademicFinding.citesInstitution(insight.citation)
            && !c.contains("ve ark") && !c.contains("et al")
        if onlyGuidelines { return .expert }
        return EvidenceTier(insight.evidenceLevel)
    }
}

// MARK: - Ayrıntılar

private struct ReportDetailsSection: View {
    let report: AnalysisReport

    private var extras: ReportExtras { report.extras }
    private var hasContext: Bool {
        report.extrasJSON != nil && (!extras.placeMinutes.isEmpty || !extras.reasonCounts.isEmpty
            || extras.mealSessionCount > 0 || extras.nearBedtimeSessionCount > 0)
    }

    var body: some View {
        VStack(spacing: 12) {
            ReportCard {
                DisclosureGroup("İçerik dağılımı") {
                    ReportContentBreakdown(report: report)
                        .padding(.top, 8)
                }
            }
            if hasContext {
                ReportCard {
                    DisclosureGroup("Nerede ve neden") {
                        ReportContextList(extras: extras)
                            .padding(.top, 8)
                    }
                }
            }
            ReportCard {
                DisclosureGroup("Yatış saati ve ekran") {
                    ReportSleepDetails(report: report)
                        .padding(.top, 8)
                }
            }
            ReportCard {
                DisclosureGroup("Tüm uyarılar (" + String(report.warnings.count) + ")") {
                    VStack(alignment: .leading, spacing: 12) {
                        if report.warnings.isEmpty {
                            Text("Bu dönemde uyarı gerektiren bir durum bulunmadı.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(Array(report.warnings.enumerated()), id: \.offset) { item in
                            ReportWarningRow(warning: item.element, compact: false)
                        }
                    }
                    .padding(.top, 8)
                }
            }
            ReportCard {
                DisclosureGroup("Bilimsel bulgular (" + String(report.academicInsights.count) + ")") {
                    VStack(alignment: .leading, spacing: 16) {
                        if report.academicInsights.isEmpty {
                            Text("Bu dönemde gösterilecek bilimsel bulgu yok.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(Array(report.academicInsights.enumerated()), id: \.offset) { item in
                            InsightRowView(insight: item.element)
                        }
                    }
                    .padding(.top, 8)
                }
            }
            Text("Bu rapor ebeveynin girdiği kayıtlara dayanır; tıbbi değerlendirme yerine geçmez.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ReportContentBreakdown: View {
    let report: AnalysisReport

    var body: some View {
        if report.contentBreakdown.isEmpty {
            Text("Bu dönemde ekran kaydı yok.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(report.contentBreakdown.sorted { $0.value > $1.value }, id: \.key) { entry in
                    ReportShareBarRow(title: entry.key, minutes: entry.value, total: report.totalScreenTimeMinutes)
                }
            }
        }
    }
}

/// Başlık + değer üstte, oran çubuğu altta: büyük yazıda taşmaz.
private struct ReportShareBarRow: View {
    let title: String
    let minutes: Int
    let total: Int

    private var percent: Int {
        total > 0 ? Int((Double(minutes) / Double(total) * 100).rounded()) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(title).font(.subheadline)
                    Spacer(minLength: 8)
                    valueText
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline)
                    valueText
                }
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5))
                    Capsule()
                        .fill(Color.blue)
                        .frame(width: geometry.size.width * CGFloat(percent) / 100)
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title + ": " + DaySummaryService.formatDuration(minutes) + ", yüzde " + String(percent))
    }

    private var valueText: some View {
        Text(DaySummaryService.formatDuration(minutes) + " (%" + String(percent) + ")")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}

private struct ReportContextList: View {
    let extras: ReportExtras

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(extras.placeMinutes.sorted { $0.value > $1.value }, id: \.key) { entry in
                let place = ScreenPlace(rawValue: entry.key)
                ReportContextRow(icon: place?.icon ?? "mappin", title: place?.title ?? entry.key,
                                 value: DaySummaryService.formatDuration(entry.value))
            }
            ForEach(extras.reasonCounts.sorted { $0.value > $1.value }, id: \.key) { entry in
                let reason = ScreenReason(rawValue: entry.key)
                ReportContextRow(icon: reason?.icon ?? "questionmark.circle", title: reason?.title ?? entry.key,
                                 value: String(entry.value) + " kayıt")
            }
            if extras.mealSessionCount > 0 {
                ReportContextRow(icon: "fork.knife", title: "Yemek sırasında", value: String(extras.mealSessionCount) + " kayıt")
            }
            if extras.nearBedtimeSessionCount > 0 {
                ReportContextRow(icon: "moon.fill", title: "Yatmadan önce", value: String(extras.nearBedtimeSessionCount) + " kayıt")
            }
        }
    }
}

private struct ReportContextRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Label(title, systemImage: icon)
                .font(.subheadline)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct ReportSleepDetails: View {
    let report: AnalysisReport

    var body: some View {
        if let sleep = report.sleepCorrelation {
            VStack(alignment: .leading, spacing: 8) {
                Text(sleep.correlation)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(sleep.screenTimeBeforeBedMinutes > 0 ? Color.orange : Color.green)
                Text(sleep.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ReportContextRow(icon: "moon.fill", title: "Planlanan yatış",
                                 value: sleep.averageBedtime.formatted(date: .omitted, time: .shortened))
                ReportContextRow(icon: "sun.max.fill", title: "Planlanan uyanış",
                                 value: sleep.averageWakeTime.formatted(date: .omitted, time: .shortened))
                ReportContextRow(icon: "iphone", title: "Yatışa yakın ekran",
                                 value: DaySummaryService.formatDuration(sleep.screenTimeBeforeBedMinutes))
            }
        } else {
            Text("Bu bölüm, ekran kayıtlarının çocuğun yatış saatine ne kadar yakın olduğunu gösterir. Bu dönemde ekran kaydı yok.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct ReportWarningRow: View {
    let warning: Warning
    let compact: Bool

    private var icon: String {
        switch warning.severity {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        }
    }

    private var color: Color {
        switch warning.severity {
        case .info: return .blue
        case .warning: return .orange
        case .critical: return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label {
                Text(warning.title)
                    .font(.subheadline.weight(.semibold))
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(color)
            }
            .accessibilityLabel(warning.severity.rawValue + ": " + warning.title)
            Text(warning.message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Label(warning.suggestedAction, systemImage: "lightbulb")
                .font(.caption)
                .foregroundStyle(.blue)
            if !compact {
                Label("Kaynak: " + warning.academicBasis, systemImage: "books.vertical")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
