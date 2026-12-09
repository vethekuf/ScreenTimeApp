import SwiftUI
import SwiftData

struct ReportsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var children: [ChildProfile]
    @Query private var reports: [AnalysisReport]
    @State private var selectedChild: ChildProfile?
    @State private var selectedReportType: AnalysisReport.ReportType = .weekly
    @State private var generatedReport: AnalysisReport?
    @State private var isGenerating = false
    @State private var showReportDetail = false
    
    private var reportGenerator: ReportGenerator {
        ReportGenerator(modelContext: modelContext)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Child Selector
                    if !children.isEmpty {
                        ChildSelectorView(selectedChild: .constant(children.first!), children: children)
                    }
                    
                    // Report Type Selector
                    ReportTypeSelectorView(selectedType: $selectedReportType)
                    
                    // Generate Button
                    GenerateReportButton(
                        isGenerating: $isGenerating,
                        child: children.first,
                        type: selectedReportType
                    ) {
                        generateReport()
                    }
                    
                    // Existing Reports
                    if !reports.isEmpty {
                        ExistingReportsView(reports: reports, onSelect: { report in
                            generatedReport = report
                            showReportDetail = true
                        })
                    }
                    
                    // Quick Insights
                    QuickInsightsView()
                }
                .padding()
            }
            .navigationTitle("Raporlar")
            .sheet(isPresented: $showReportDetail) {
                if let report = generatedReport {
                    ReportDetailView(report: report)
                }
            }
        }
    }
    
    private func generateReport() {
        guard let child = children.first else { return }
        isGenerating = true
        
        Task {
            let report = await reportGenerator.generateReport(
                for: child,
                type: selectedReportType
            )
            await MainActor.run {
                generatedReport = report
                isGenerating = false
            }
        }
    }
}

struct ReportTypeSelectorView: View {
    @Binding var selectedType: AnalysisReport.ReportType
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rapor Türü")
                .font(.headline)
            
            Picker("Rapor Türü", selection: $selectedType) {
                ForEach(AnalysisReport.ReportType.allCases) { type in
                    Text(type.rawValue)
                        .tag(type)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct GenerateReportButton: View {
    @Binding var isGenerating: Bool
    let child: ChildProfile?
    let type: AnalysisReport.ReportType
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Spacer()
                if isGenerating {
                    ProgressView()
                        .padding(.trailing, 8)
                }
                Text(isGenerating ? "Oluşturuluyor..." : "\(child?.name ?? "Çocuk") için \(type.rawValue) Oluştur")
                    .fontWeight(.semibold)
                Spacer()
            }
        }
        .disabled(child == nil)
        .buttonStyle(.borderedProminent)
        .padding(.horizontal)
    }
}

struct ExistingReportsView: View {
    let reports: [AnalysisReport]
    let onSelect: (AnalysisReport) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Kaydedilmiş Raporlar")
                .font(.headline)
            
            ForEach(reports.sorted { $0.generatedAt > $1.generatedAt }) { report in
                ReportListItemView(report: report) {
                    // Would open detail
                }
            }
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
                    Text(report.reportType.rawValue)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text("\(report.periodStart.formatted(date: .abbreviated, time: .omitted)) - \(report.periodEnd.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 16) {
                        Label("\(report.totalScreenTimeMinutes) dk", systemImage: "clock")
                        Label("%\(Int(report.coViewingRate * 100)) birlikte", systemImage: "eye")
                        Label("\(report.warnings.count) uyarı", systemImage: "exclamationmark.triangle")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct QuickInsightsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hızlı İpuçları")
                .font(.headline)
            
            ForEach(quickInsights, id: \.title) { insight in
                InsightCardView(insight: insight)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private let quickInsights = [
        QuickInsight(title: "Yoğun Gün Protokolü", description: "Pzt/Prş 19:15+ eve giriş → Ekran 0-10dk (sesli kitap) TERCİH. 40dk verilmirse: Fizyolojik sıfırlama → 30dk sakin → 21:00 uyku.", icon: "clock.badge.exclamationmark", color: .red),
        QuickInsight(title: "Hafta Sonu Karar Kuralı", description: "Dün ≤21:30 yatışsa → sabah ekran VAR (35-40dk). >22:00 yatışsa → EKRAN YOK. 08:30 kesin bitiş.", icon: "calendar.badge.clock", color: .blue),
        QuickInsight(title: "MentalUP Kullanımı", description: "Yoğun gün (Pzt/Prş) YOK. Sal/Çar/Cum 10dk. Haftada 3-4x. Yorgunlukta faydasız (Sop & Hançer 2025).", icon: "brain.head.profile", color: .orange),
        QuickInsight(title: "Lingokids = Ses Alışması", description: "TR arayüzü YOK. Co-viewing ZORUNLU. 'Jump! — Zıpla!' Türkçe karşılık verin. Dil öğretir YOK.", icon: "speaker.wave.2", color: .orange),
    ]
}

struct InsightCardView: View {
    let insight: QuickInsight
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: insight.icon)
                .font(.title2)
                .foregroundStyle(insight.color)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(insight.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

struct QuickInsight {
    let title: String
    let description: String
    let icon: String
    let color: Color
}