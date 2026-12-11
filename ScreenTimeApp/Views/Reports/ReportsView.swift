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

/// Açık olan rapor ve başlangıç bölümü
struct PresentedReport: Identifiable {
    let id = UUID()
    let report: AnalysisReport
    let section: Int
}

struct ReportsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var router: AppRouter
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \AnalysisReport.generatedAt, order: .reverse) private var reports: [AnalysisReport]
    @Query(sort: \ScreenSession.startTime, order: .reverse) private var sessions: [ScreenSession]
    @State private var selectedReportType: AnalysisReport.ReportType = .weekly
    @State private var isGenerating = false
    @State private var presented: PresentedReport?
    @State private var showNoChildAlert = false
    @State private var pendingRequest: AppRouter.ReportRequest?
    @State private var showAllReports = false
    @State private var reportPendingDelete: AnalysisReport?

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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if children.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                            Text("Rapor oluşturmak için önce Ayarlar'dan bir çocuk profili ekleyin.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Ayarlara Git") { router.go(to: .settings) }
                                .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        ChildSelectorView(selectedChild: selectedChildBinding, children: children)
                    }

                    ReportTypeSelectorView(selectedType: $selectedReportType)

                    GenerateReportButton(
                        isGenerating: isGenerating,
                        child: selectedChild,
                        type: selectedReportType
                    ) {
                        generateReport(childId: selectedChild?.id, type: selectedReportType, section: 0, save: true)
                    }

                    if !childReports.isEmpty {
                        ExistingReportsView(
                            reports: showAllReports ? childReports : Array(childReports.prefix(5)),
                            totalCount: childReports.count,
                            showAll: $showAllReports,
                            onSelect: { report in
                                presented = PresentedReport(report: report, section: 0)
                            },
                            onDelete: { report in
                                reportPendingDelete = report
                            }
                        )
                    }

                    QuickInsightsView(sessions: sessions, children: children)
                }
                .padding()
            }
            .navigationTitle("Raporlar")
            .onAppear { handleRouterRequest() }
            .onChange(of: router.reportRequest) { _, _ in handleRouterRequest() }
            .onChange(of: isGenerating) { _, generating in
                // Hazırlanırken gelen istek kaybolmasın
                if !generating, let request = pendingRequest {
                    pendingRequest = nil
                    run(request)
                }
            }
            .sheet(item: $presented) { item in
                ReportDetailView(report: item.report, initialSection: item.section)
            }
            .alert("Çocuk profili yok", isPresented: $showNoChildAlert) {
                Button("Ayarlara Git") { router.go(to: .settings) }
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Rapor görüntülemek için önce bir çocuk profili ekleyin.")
            }
            .confirmationDialog("Rapor silinsin mi?", isPresented: Binding(get: { reportPendingDelete != nil }, set: { if !$0 { reportPendingDelete = nil } }), titleVisibility: .visible) {
                Button("Raporu Sil", role: .destructive) {
                    if let report = reportPendingDelete {
                        modelContext.delete(report)
                        try? modelContext.save()
                    }
                    reportPendingDelete = nil
                }
                Button("Vazgeç", role: .cancel) { reportPendingDelete = nil }
            } message: {
                Text("Kayıtlı rapor silinir; izleme kayıtları etkilenmez.")
            }
        }
    }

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
            showNoChildAlert = true
            return
        }
        generateReport(childId: child.id, type: request.type, section: request.section, save: false)
    }

    /// Raporu oluşturur. `save` true ise "Kaydedilmiş Raporlar" listesine eklenir.
    private func generateReport(childId: UUID?, type: AnalysisReport.ReportType, section: Int, save: Bool) {
        guard let child = children.first(where: { $0.id == childId }), !isGenerating else { return }
        isGenerating = true
        Task { @MainActor in
            let generator = ReportGenerator(modelContext: modelContext)
            let report = await generator.generateReport(for: child, type: type)
            if save {
                modelContext.insert(report)
                try? modelContext.save()
            }
            isGenerating = false
            presented = PresentedReport(report: report, section: section)
        }
    }
}

struct ReportTypeSelectorView: View {
    @Binding var selectedType: AnalysisReport.ReportType

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rapor Dönemi")
                .font(.headline)

            Picker("Rapor Dönemi", selection: $selectedType) {
                ForEach(AnalysisReport.ReportType.allCases, id: \.self) { type in
                    Text(type.shortName).tag(type)
                }
            }
            .pickerStyle(.segmented)

            Text(selectedType == .daily ? "Bugün 00:00'dan şu ana kadar." : "Bugün dahil son \(selectedType.days) takvim günü.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct GenerateReportButton: View {
    let isGenerating: Bool
    let child: ChildProfile?
    let type: AnalysisReport.ReportType
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Spacer()
                if isGenerating {
                    ProgressView().padding(.trailing, 8)
                }
                Text(isGenerating ? "Hazırlanıyor..." : "\(child?.name ?? "Çocuk") için \(type.title) Oluştur")
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
            }
        }
        .disabled(child == nil || isGenerating)
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }
}

struct ExistingReportsView: View {
    let reports: [AnalysisReport]
    let totalCount: Int
    @Binding var showAll: Bool
    let onSelect: (AnalysisReport) -> Void
    let onDelete: (AnalysisReport) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Kaydedilmiş Raporlar (\(totalCount))")
                .font(.headline)

            ForEach(reports) { report in
                ReportListItemView(report: report) {
                    onSelect(report)
                }
                .contextMenu {
                    Button(role: .destructive) {
                        onDelete(report)
                    } label: {
                        Label("Raporu Sil", systemImage: "trash")
                    }
                }
            }

            if totalCount > 5 {
                Button(showAll ? "Daha az göster" : "Tümünü göster (\(totalCount))") {
                    showAll.toggle()
                }
                .font(.subheadline)
            }

            Text("Kaydedilmiş rapor, oluşturulduğu andaki durumu gösterir. Silmek için rapora basılı tutun.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ReportListItemView: View {
    let report: AnalysisReport
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(report.reportType.title)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text("\(report.periodStart.formatted(date: .abbreviated, time: .omitted)) – \(report.periodEnd.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("Oluşturuldu: \(report.generatedAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 16) {
                        Label("\(report.totalScreenTimeMinutes) dk", systemImage: "clock")
                        Label("%\(Int((report.coViewingRate * 100).rounded())) birlikte", systemImage: "person.2")
                        Label("\(report.warnings.count) uyarı", systemImage: "exclamationmark.triangle")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
// MARK: - Hızlı İpuçları (tüm çocuklar için genel)
struct QuickInsightsView: View {
    let sessions: [ScreenSession]
    let children: [ChildProfile]
    @State private var topic: GeneralInsight.Topic?
    @State private var selected: GeneralInsight?

    private var insights: [GeneralInsight] {
        GeneralInsights.daily(count: 3, topic: topic)
    }

    /// Son 7 günde tüm çocuklar için genel tablo
    private var weekStats: (avgPerChild: Int, coViewing: Int, evening: Int)? {
        guard !children.isEmpty else { return nil }
        let (start, end) = ReportGenerator.period(for: .weekly)
        let recent = sessions.filter { $0.overlaps(from: start, to: end) }
        guard !recent.isEmpty else { return nil }
        let total = recent.reduce(0) { $0 + $1.minutes(from: start, to: end) }
        let coMinutes = recent.filter(\.coViewing).reduce(0) { $0 + $1.minutes(from: start, to: end) }
        let avg = Int((Double(total) / 7.0 / Double(max(1, children.count))).rounded())
        let co = total > 0 ? Int((Double(coMinutes) / Double(total) * 100).rounded()) : 0
        let cal = Calendar.current
        let evening = recent.filter { s in
            let endHour = cal.component(.hour, from: s.endTime)
            return endHour >= 19 || endHour < 6 || !cal.isDate(s.startTime, inSameDayAs: s.endTime)
        }.count
        return (avg, co, evening)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Hızlı İpuçları")
                    .font(.headline)
                Spacer()
                NavigationLink {
                    GeneralInsightsListView()
                } label: {
                    Text("Tümü")
                        .font(.subheadline)
                }
            }
            Text("Tüm çocuklar için geçerli, bilimsel kaynaklı öneriler. Her gün yenilenir.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    TopicChip(title: "Bugün", icon: "sparkles", color: .blue, isSelected: topic == nil) { topic = nil }
                    ForEach(GeneralInsight.Topic.allCases) { t in
                        TopicChip(title: t.rawValue, icon: t.icon, color: t.color, isSelected: topic == t) { topic = t }
                    }
                }
            }

            if let stats = weekStats {
                HStack(spacing: 10) {
                    MiniStat(value: "\(stats.avgPerChild) dk", label: "Çocuk başı günlük ort.", color: stats.avgPerChild <= 60 ? .green : .orange)
                    MiniStat(value: "%\(stats.coViewing)", label: "Birlikte izlenen süre", color: stats.coViewing >= 50 ? .green : .orange)
                    MiniStat(value: "\(stats.evening)", label: "19:00 sonrası biten kayıt", color: stats.evening == 0 ? .green : .orange)
                }
            }

            ForEach(insights) { insight in
                Button {
                    selected = insight
                } label: {
                    InsightCardView(insight: insight)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .sheet(item: $selected) { insight in
            GeneralInsightDetailView(insight: insight)
        }
    }
}

struct TopicChip: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .foregroundStyle(isSelected ? Color.white : color)
                .background(Capsule().fill(isSelected ? color : color.opacity(0.12)))
        }
        .buttonStyle(.plain)
    }
}

struct MiniStat: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct InsightCardView: View {
    let insight: GeneralInsight

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: insight.topic.icon)
                .font(.title3)
                .foregroundStyle(insight.topic.color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                Text(insight.body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                HStack(spacing: 6) {
                    Text(insight.evidence.rawValue)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(insight.evidence.color.opacity(0.15))
                        .foregroundStyle(insight.evidence.color)
                        .clipShape(Capsule())
                    Text(insight.source)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
    }
}

struct GeneralInsightDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let insight: GeneralInsight

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Label(insight.topic.rawValue, systemImage: insight.topic.icon)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(insight.topic.color.opacity(0.15))
                        .foregroundStyle(insight.topic.color)
                        .clipShape(Capsule())

                    Text(insight.title)
                        .font(.title2.weight(.bold))

                    Text(insight.body)
                        .font(.body)

                    VStack(alignment: .leading, spacing: 6) {
                        Label("Ne yapabilirsiniz?", systemImage: "lightbulb.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.orange)
                        Text(insight.action)
                            .font(.subheadline)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(insight.evidence.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(insight.evidence.color)
                        Text("Kaynak: \(insight.source)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        if let url = insight.doiURL {
                            Link(destination: url) {
                                Label("Makaleyi aç", systemImage: "arrow.up.right.square")
                                    .font(.caption.weight(.semibold))
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text("Genel bilgilendirme amaçlıdır; tıbbi tavsiye yerine geçmez.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding()
            }
            .navigationTitle("İpucu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
}

struct GeneralInsightsListView: View {
    @State private var selected: GeneralInsight?

    var body: some View {
        List {
            ForEach(GeneralInsight.Topic.allCases) { topic in
                Section {
                    ForEach(GeneralInsights.all.filter { $0.topic == topic }) { insight in
                        Button {
                            selected = insight
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(insight.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(insight.source)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Label(topic.rawValue, systemImage: topic.icon)
                }
            }
        }
        .navigationTitle("Tüm İpuçları")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selected) { insight in
            GeneralInsightDetailView(insight: insight)
        }
    }
}
