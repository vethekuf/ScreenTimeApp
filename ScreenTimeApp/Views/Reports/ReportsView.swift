import SwiftUI
import SwiftData

extension AnalysisReport.ReportType {
    /// Seçicide gösterilen kısa ad (kayıtlı değer `rawValue` değişmez)
    var shortName: String {
        switch self {
        case .daily: return "Bugün"
        case .threeDays: return "3 Gün"
        case .weekly: return "7 Gün"
        case .biweekly: return "15 Gün"
        case .monthly: return "30 Gün"
        }
    }

    var title: String {
        switch self {
        case .daily: return "Günlük Rapor"
        case .threeDays: return "3 Günlük Rapor"
        case .weekly: return "Haftalık Rapor"
        case .biweekly: return "15 Günlük Rapor"
        case .monthly: return "Aylık Rapor"
        }
    }
}

/// Açık olan rapor, başlangıç bölümü ve kip
struct PresentedReport: Identifiable {
    let id = UUID()
    let report: AnalysisReport
    let section: Int
    let mode: ReportDetailView.Mode
}

/// Raporlar sekmesi. List tabanlıdır: kaydırarak, bağlam menüsüyle ve VoiceOver eylemiyle silme (hepsi onaylı).
/// "Raporu Görüntüle" her zaman önizleme açar; kaydetme yalnız detaydaki "Raporu Kaydet" ile yapılır.
struct ReportsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var router: AppRouter
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \AnalysisReport.generatedAt, order: .reverse) private var reports: [AnalysisReport]

    @State private var selectedReportType: AnalysisReport.ReportType = .weekly
    @State private var isGenerating = false
    @State private var presented: PresentedReport?
    @State private var pendingRequest: AppRouter.ReportRequest?
    @State private var showAllReports = false
    /// nil: henüz hesaplanmadı
    @State private var periodHasRecords: Bool?

    // Silme
    @State private var reportPendingDelete: AnalysisReport?
    @State private var showDeleteDialog = false
    @State private var deleteAfterDismiss: AnalysisReport?
    @State private var errorMessage: String?
    @State private var toast: UndoToastData?
    @State private var shareTarget: AnalysisReport?

    init() {}

    private var selectedChild: ChildProfile? {
        children.first(where: { $0.id == router.selectedChildId }) ?? children.first
    }

    private var selectedChildBinding: Binding<ChildProfile?> {
        Binding(get: { selectedChild }, set: { router.selectedChildId = $0?.id })
    }

    private var childReports: [AnalysisReport] {
        guard let child = selectedChild else { return [] }
        return reports.filter { $0.childId == child.id }
    }

    private var visibleReports: [AnalysisReport] {
        showAllReports ? childReports : Array(childReports.prefix(5))
    }

    /// Yeniden kontrol anahtarı: çocuk + dönem
    private var refreshKey: String {
        (selectedChild?.id.uuidString ?? "-") + "|" + selectedReportType.rawValue
    }

    var body: some View {
        NavigationStack {
            List {
                childSection
                periodSection
                if selectedChild != nil {
                    actionSection
                    savedSection
                }
            }
            .listStyle(.insetGrouped)
            // Paylaşım sayfası rapor sayfasından ayrı seviyede (aynı görünümde iki sheet olmasın)
            .sheet(item: $shareTarget) { report in
                ReportShareOptionsView(report: report, child: children.first(where: { $0.id == report.childId }))
            }
            .navigationTitle("Raporlar")
            .onAppear {
                refreshRecordState()
                handleRouterRequest()
            }
            .onChange(of: refreshKey) { _, _ in refreshRecordState() }
            .onChange(of: router.reportRequest) { _, _ in handleRouterRequest() }
            .onChange(of: isGenerating) { _, generating in
                // Hazırlanırken gelen istek kaybolmasın
                if !generating, let request = pendingRequest {
                    pendingRequest = nil
                    run(request)
                }
            }
            .sheet(item: $presented, onDismiss: handleSheetDismiss) { item in
                ReportDetailView(
                    report: item.report,
                    child: children.first(where: { $0.id == item.report.childId }),
                    mode: item.mode,
                    initialSection: item.section,
                    onSave: { _ in
                        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
                    },
                    onDeleteRequest: { report in
                        deleteAfterDismiss = report
                    }
                )
            }
            .confirmationDialog("Bu rapor silinsin mi?", isPresented: $showDeleteDialog,
                                titleVisibility: .visible, presenting: reportPendingDelete) { report in
                Button("Raporu Sil", role: .destructive) { deleteReport(report) }
                Button("Vazgeç", role: .cancel) { reportPendingDelete = nil }
            } message: { _ in
                Text("Kayıtlı rapor silinir; ekran ve etkinlik kayıtlarınız etkilenmez.")
            }
            .alert("İşlem tamamlanamadı", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .overlay(alignment: .bottom) {
                UndoToast(data: $toast) {}
            }
        }
    }

    // MARK: - Bölümler

    @ViewBuilder
    private var childSection: some View {
        if children.isEmpty {
            Section {
                VStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text("Rapor için bir çocuk profili gerekli")
                        .font(.headline)
                    Text("Ayarlar'dan çocuğunuzun profilini ekleyin.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Çocuk Ekle") { router.go(to: .settings) }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        } else {
            Section {
                ChildSelectorView(selectedChild: selectedChildBinding, children: children)
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                if children.count >= 2 {
                    NavigationLink {
                        FamilyOverviewView()
                    } label: {
                        Label("Tüm Aile", systemImage: "person.3.fill")
                    }
                }
            } header: {
                Text("Kimin raporu?")
            }
        }
    }

    private var periodSection: some View {
        Section {
            ReportPeriodPicker(selection: $selectedReportType)
        } header: {
            Text("Dönem")
        } footer: {
            Text(selectedReportType == .daily ? "Bugün 00:00'dan şu ana kadar." : "Bugün dahil son " + String(selectedReportType.days) + " takvim günü.")
        }
    }

    @ViewBuilder
    private var actionSection: some View {
        Section {
            if periodHasRecords == false {
                ReportEmptyStateView(
                    type: selectedReportType,
                    canMarkScreenFree: canMarkToday,
                    onAddScreen: { router.openRecordEntry(.screen) },
                    onAddScreenFree: { router.openRecordEntry(.screenFree) },
                    onMarkScreenFree: markTodayScreenFree
                )
            } else {
                Button {
                    generatePreview(childId: selectedChild?.id, type: selectedReportType, section: 0)
                } label: {
                    HStack {
                        Spacer()
                        if isGenerating {
                            ProgressView()
                                .padding(.trailing, 8)
                        }
                        Text(isGenerating ? "Hazırlanıyor..." : "Raporu Görüntüle")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isGenerating || selectedChild == nil)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
        } footer: {
            if periodHasRecords != false {
                Text("Rapor önce önizleme olarak açılır; saklamak isterseniz \"Raporu Kaydet\"e basın.")
            }
        }
    }

    private var savedSection: some View {
        Section {
            if childReports.isEmpty {
                Text("Henüz kaydedilmiş rapor yok.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(visibleReports) { report in
                Button {
                    presented = PresentedReport(report: report, section: 0, mode: .saved)
                } label: {
                    ReportListRow(report: report)
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        askDelete(report, fromContextMenu: false)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
                .contextMenu {
                    Button {
                        shareTarget = report
                    } label: {
                        Label("Paylaş", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        askDelete(report, fromContextMenu: true)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
                .accessibilityAction(named: "Sil") {
                    askDelete(report, fromContextMenu: false)
                }
            }
            if childReports.count > 5 {
                Button(showAllReports ? "Daha az göster" : "Tümünü göster (" + String(childReports.count) + ")") {
                    showAllReports.toggle()
                }
                .font(.subheadline)
            }
        } header: {
            Text("Kaydedilmiş Raporlar (" + String(childReports.count) + ")")
        } footer: {
            Text("Kaydedilmiş rapor, kaydedildiği andaki durumu gösterir. Silmek için sola kaydırın.")
        }
    }

    // MARK: - Kayıt durumu

    private var canMarkToday: Bool {
        guard let child = selectedChild else { return false }
        return ScreenFreeDayService.canMark(childId: child.id, day: Date(), childAgeMonths: child.ageInMonths, in: modelContext)
    }

    private func refreshRecordState() {
        guard let child = selectedChild else {
            periodHasRecords = nil
            return
        }
        let generator = ReportGenerator(modelContext: modelContext)
        periodHasRecords = generator.hasAnyRecord(childId: child.id, type: selectedReportType)
    }

    private func markTodayScreenFree() {
        guard let child = selectedChild else { return }
        do {
            try ScreenFreeDayService.mark(childId: child.id, day: Date(), in: modelContext)
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
            refreshRecordState()
            if periodHasRecords == true {
                generatePreview(childId: child.id, type: selectedReportType, section: 0)
            }
        } catch {
            errorMessage = "Gün ekransız olarak işaretlenemedi: " + error.localizedDescription
        }
    }

    // MARK: - Yönlendirici istekleri (bildirim, Bugün)

    private func handleRouterRequest() {
        guard let request = router.reportRequest else { return }
        router.reportRequest = nil
        if isGenerating {
            pendingRequest = request
        } else {
            run(request)
        }
    }

    private func run(_ request: AppRouter.ReportRequest) {
        selectedReportType = request.type
        if let id = request.childId, children.contains(where: { $0.id == id }) {
            router.selectedChildId = id
        }
        guard let child = children.first(where: { $0.id == request.childId }) ?? selectedChild else {
            return
        }
        // Aynı kural: dönemde kayıt yoksa rapor açılmaz, boş durum gösterilir
        let generator = ReportGenerator(modelContext: modelContext)
        let hasRecords = generator.hasAnyRecord(childId: child.id, type: request.type)
        periodHasRecords = hasRecords
        guard hasRecords else { return }
        generatePreview(childId: child.id, type: request.type,
                        section: ReportDetailView.section(forLegacyIndex: request.section))
    }

    /// Raporu oluşturur ve önizleme olarak açar. KAYDETMEZ.
    private func generatePreview(childId: UUID?, type: AnalysisReport.ReportType, section: Int) {
        guard let child = children.first(where: { $0.id == childId }), !isGenerating else { return }
        isGenerating = true
        Task { @MainActor in
            let generator = ReportGenerator(modelContext: modelContext)
            guard generator.hasAnyRecord(childId: child.id, type: type) else {
                periodHasRecords = false
                isGenerating = false
                return
            }
            let report = await generator.generateReport(for: child, type: type)
            isGenerating = false
            presented = PresentedReport(report: report, section: section, mode: .preview)
        }
    }

    // MARK: - Silme

    private func askDelete(_ report: AnalysisReport, fromContextMenu: Bool) {
        reportPendingDelete = report
        if fromContextMenu {
            // Bağlam menüsü kapanırken diyalog sunulamayabiliyor: kısa bekleme
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showDeleteDialog = true }
        } else {
            showDeleteDialog = true
        }
    }

    /// Detay sayfası tamamen kapandıktan sonra çağrılır (silinmiş modele erişim çökmesi olmasın).
    private func handleSheetDismiss() {
        if let report = deleteAfterDismiss {
            deleteAfterDismiss = nil
            deleteReport(report)
        }
    }

    private func deleteReport(_ report: AnalysisReport) {
        reportPendingDelete = nil
        if shareTarget?.id == report.id { shareTarget = nil }
        modelContext.delete(report)
        do {
            try modelContext.save()
            toast = UndoToastData(message: "Rapor silindi.", undoTitle: nil)
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
        } catch {
            modelContext.rollback()
            errorMessage = "Rapor silinemedi: " + error.localizedDescription
        }
    }
}

// MARK: - Dönem seçici

/// "Bugün / 7 Gün / 30 Gün" + "Diğer" menüsü (3 ve 15 gün). Beşli segment büyük yazıda sığmıyor.
private struct ReportPeriodPicker: View {
    @Binding var selection: AnalysisReport.ReportType

    private let mainTypes: [AnalysisReport.ReportType] = [.daily, .weekly, .monthly]
    private let otherTypes: [AnalysisReport.ReportType] = [.threeDays, .biweekly]

    private var isOther: Bool { otherTypes.contains(selection) }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                segmented
                otherMenu
            }
            VStack(alignment: .leading, spacing: 8) {
                segmented
                otherMenu
            }
        }
    }

    private var segmented: some View {
        Picker("Rapor dönemi", selection: $selection) {
            ForEach(mainTypes, id: \.self) { type in
                Text(type.shortName).tag(type)
            }
            if isOther {
                Text(selection.shortName).tag(selection)
            }
        }
        .pickerStyle(.segmented)
    }

    private var otherMenu: some View {
        Menu {
            ForEach(otherTypes, id: \.self) { type in
                Button {
                    selection = type
                } label: {
                    if type == selection {
                        Label(type.shortName, systemImage: "checkmark")
                    } else {
                        Text(type.shortName)
                    }
                }
            }
        } label: {
            Label("Diğer", systemImage: "ellipsis.circle")
                .labelStyle(.titleAndIcon)
        }
        .fixedSize()
    }
}

// MARK: - Kayıtlı rapor satırı

private struct ReportListRow: View {
    let report: AnalysisReport

    private var periodText: String {
        let start = report.periodStart.formatted(.dateTime.day().month(.abbreviated))
        let end = report.periodEnd.formatted(.dateTime.day().month(.abbreviated))
        return report.reportType == .daily ? end : start + " – " + end
    }

    private var summaryText: String {
        var parts: [String] = []
        if report.reportType == .daily {
            parts.append(DaySummaryService.formatDuration(report.totalScreenTimeMinutes) + " ekran")
        } else {
            parts.append(DaySummaryService.formatDuration(Int(report.averageDailyMinutes.rounded())) + "/gün ekran")
        }
        if report.extrasJSON != nil {
            parts.append(DaySummaryService.formatDuration(report.extras.screenFreeMinutes) + " ekransız")
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(report.reportType.title)
                    .font(.subheadline.weight(.semibold))
                Text(periodText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Kaydedildi: " + report.generatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(summaryText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Raporu açmak için iki kez dokunun")
    }
}
