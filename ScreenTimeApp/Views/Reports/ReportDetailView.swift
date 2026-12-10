import SwiftUI
import SwiftData

struct ReportDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var children: [ChildProfile]
    let report: AnalysisReport
    @State private var showShareSheet = false
    @State private var selectedSection: Int

    private let sections = ["Özet", "İçerik", "Uyarılar", "Öneriler", "Bulgular", "Uyku"]

    init(report: AnalysisReport, initialSection: Int = 0) {
        self.report = report
        _selectedSection = State(initialValue: initialSection)
    }

    private var reportGenerator: ReportGenerator {
        ReportGenerator(modelContext: modelContext)
    }

    private var reportChild: ChildProfile {
        children.first(where: { $0.id == report.childId })
            ?? ChildProfile(name: "Çocuk", birthDate: Date(), gender: "", dailyLimitMinutes: 60)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    ReportHeaderView(report: report)
                    
                    // Section Picker
                    Picker("Bölüm", selection: $selectedSection) {
                        ForEach(sections.indices, id: \.self) { index in
                            Text(sections[index]).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    // Content
                    Group {
                        switch selectedSection {
                        case 0: SummarySection(report: report)
                        case 1: ContentSection(report: report)
                        case 2: WarningsSection(report: report)
                        case 3: RecommendationsSection(report: report)
                        case 4: InsightsSection(report: report)
                        case 5: SleepSection(report: report)
                        default: EmptyView()
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("Rapor Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(items: [reportGenerator.formatDetailedReport(report, child: reportChild)])
            }
        }
    }
}

// MARK: - Report Header
struct ReportHeaderView: View {
    let report: AnalysisReport
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(report.reportType.title)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("\(report.periodStart.formatted(date: .abbreviated, time: .omitted)) - \(report.periodEnd.formatted(date: .abbreviated, time: .omitted))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(report.totalScreenTimeMinutes) dk")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(totalTimeColor)
                    
                    Text("Toplam Ekran")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Key Metrics
            HStack(spacing: 16) {
                MetricCard(title: "Günlük Ort.", value: "\(Int(report.averageDailyMinutes)) dk", icon: "calendar", color: .blue)
                MetricCard(title: "Ort. Oturum", value: "\(Int(report.averageSessionDuration)) dk", icon: "clock", color: .orange)
                MetricCard(title: "Birlikte", value: "%\(Int(report.coViewingRate * 100))", icon: "eye.fill", color: .green)
                MetricCard(title: "Oturumlar", value: "\(report.contentBreakdown.values.reduce(0, +) > 0 ? report.contentBreakdown.count : 0)", icon: "film.stack", color: .purple)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 16)
        .background(Color(.systemGray6))
    }
    
    private var totalTimeColor: Color {
        return .primary
    }
}

// MARK: - Summary Section
struct SummarySection: View {
    let report: AnalysisReport
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Content Breakdown Chart
            if !report.contentBreakdown.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("İçerik Dağılımı")
                        .font(.headline)
                    
                    ForEach(report.contentBreakdown.sorted { $0.value > $1.value }, id: \.key) { category, minutes in
                        let percentage = report.totalScreenTimeMinutes > 0 ? Double(minutes) / Double(report.totalScreenTimeMinutes) * 100 : 0
                        
                        HStack {
                            Text(category)
                                .font(.subheadline)
                                .frame(width: 150, alignment: .leading)
                            
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Rectangle()
                                        .fill(Color(.systemGray5))
                                        .frame(height: 24)
                                        .clipShape(Capsule())
                                    
                                    Rectangle()
                                        .fill(categoryColor(category))
                                        .frame(width: geometry.size.width * percentage / 100, height: 24)
                                        .clipShape(Capsule())
                                }
                            }
                            .frame(height: 24)
                            
                            Text("\(minutes) dk (%\(Int(percentage)))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 80, alignment: .trailing)
                        }
                        .frame(height: 24)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            
            // Risk Distribution
            if !report.riskDistribution.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Risk Dağılımı")
                        .font(.headline)
                    
                    HStack(spacing: 16) {
                        ForEach(["Yüksek", "Orta", "Düşük", "Bilinmiyor"], id: \.self) { risk in
                            let count = report.riskDistribution[risk] ?? 0
                            VStack(spacing: 4) {
                                Text("\(count)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(riskColor(risk))
                                
                                Text(risk)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(riskColor(risk).opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            
            // Context Breakdown
            if !report.contextBreakdown.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Bağlam Dağılımı")
                        .font(.headline)
                    
                    ForEach(report.contextBreakdown.sorted { $0.value > $1.value }, id: \.key) { context, count in
                        HStack {
                            Text(context)
                                .font(.subheadline)
                            Spacer()
                            Text("\(count) oturum")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal)
    }
    
    private func categoryColor(_ category: String) -> Color {
        if category.contains("YouTube") || category.contains("Serbest") { return .red }
        if category.contains("Eğitim") || category.contains("Bilim") { return .green }
        if category.contains("Satranç") || category.contains("Yazı") { return .blue }
        if category.contains("Sesli") || category.contains("TV") { return .orange }
        return .gray
    }
    
    private func riskColor(_ risk: String) -> Color {
        switch risk {
        case "Yüksek": return .red
        case "Orta": return .orange
        case "Düşük": return .green
        default: return .gray
        }
    }
}

// MARK: - Content Section
struct ContentSection: View {
    let report: AnalysisReport
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(report.contentBreakdown.sorted { $0.value > $1.value }, id: \.key) { category, minutes in
                let percentage = report.totalScreenTimeMinutes > 0 ? Double(minutes) / Double(report.totalScreenTimeMinutes) * 100 : 0
                
                HStack {
                    Circle()
                        .fill(categoryColor(category))
                        .frame(width: 12, height: 12)
                    
                    Text(category)
                        .font(.subheadline)
                    
                    Spacer()
                    
                    Text("\(minutes) dk")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text("%\(Int(percentage))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal)
    }
    
    private func categoryColor(_ category: String) -> Color {
        if category.contains("YouTube") || category.contains("Serbest") { return .red }
        if category.contains("Eğitim") || category.contains("Bilim") { return .green }
        if category.contains("Satranç") || category.contains("Yazı") { return .blue }
        if category.contains("Sesli") || category.contains("TV") { return .orange }
        return .gray
    }
}

// MARK: - Warnings Section
struct WarningsSection: View {
    let report: AnalysisReport
    
    var body: some View {
        if report.warnings.isEmpty {
            ContentUnavailableView(
                "Uyarı Yok",
                systemImage: "checkmark.circle.fill",
                description: Text("Bu dönemde herhangi bir uyarı oluşturulmadı. Harika!")
            )
        } else {
            List {
                ForEach(report.warnings) { warning in
                    WarningRowView(warning: warning)
                }
            }
            .listStyle(.plain)
        }
    }
}

struct WarningRowView: View {
    let warning: Warning
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: severityIcon(warning.severity))
                    .foregroundStyle(severityColor(warning.severity))
                
                Text(warning.title)
                    .font(.headline)
                
                Spacer()
                
                Text(warning.severity.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(severityColor(warning.severity).opacity(0.2))
                    .foregroundStyle(severityColor(warning.severity))
                    .clipShape(Capsule())
            }
            
            Text(warning.message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                Text("📚 Akademik Dayanak:")
                    .font(.caption)
                    .fontWeight(.medium)
                Text(warning.academicBasis)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text("💡 Önerilen Aksiyon:")
                    .font(.caption)
                    .fontWeight(.medium)
                Text(warning.suggestedAction)
                    .font(.caption)
                    .foregroundStyle(.blue)
            }
            .padding(.vertical, 4)
        }
        .padding(.vertical, 8)
    }
    
    private func severityIcon(_ severity: Warning.Severity) -> String {
        switch severity {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        }
    }
    
    private func severityColor(_ severity: Warning.Severity) -> Color {
        switch severity {
        case .info: return .blue
        case .warning: return .orange
        case .critical: return .red
        }
    }
}

// MARK: - Recommendations Section
struct RecommendationsSection: View {
    let report: AnalysisReport
    
    var body: some View {
        if report.recommendations.isEmpty {
            ContentUnavailableView(
                "Öneri Yok",
                systemImage: "checkmark.circle.fill",
                description: Text("Bu dönemde özel öneri bulunmuyor.")
            )
        } else {
            List {
                ForEach(report.recommendations) { rec in
                    RecommendationRowView(recommendation: rec)
                }
            }
            .listStyle(.plain)
        }
    }
}

struct RecommendationRowView: View {
    let recommendation: Recommendation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: priorityIcon(recommendation.priority))
                    .foregroundStyle(priorityColor(recommendation.priority))
                
                Text(recommendation.title)
                    .font(.headline)
                
                Spacer()
                
                Text(recommendation.priority.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(priorityColor(recommendation.priority).opacity(0.2))
                    .foregroundStyle(priorityColor(recommendation.priority))
                    .clipShape(Capsule())
            }
            
            Text(recommendation.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            if !recommendation.actionItems.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Yapılacaklar:")
                        .font(.caption)
                        .fontWeight(.medium)
                    
                    ForEach(recommendation.actionItems, id: \.self) { item in
                        HStack {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 6))
                                .foregroundStyle(.secondary)
                            Text(item)
                                .font(.subheadline)
                        }
                    }
                }
                .padding(.top, 4)
            }
            
            if let citation = recommendation.citation {
                Text("📚 \(citation)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
    
    private func priorityIcon(_ priority: Recommendation.Priority) -> String {
        switch priority {
        case .critical: return "exclamationmark.octagon.fill"
        case .high: return "exclamationmark.triangle.fill"
        case .medium: return "exclamationmark.circle.fill"
        case .low: return "info.circle.fill"
        }
    }
    
    private func priorityColor(_ priority: Recommendation.Priority) -> Color {
        switch priority {
        case .critical: return .red
        case .high: return .orange
        case .medium: return .yellow
        case .low: return .blue
        }
    }
}

// MARK: - Insights Section
struct InsightsSection: View {
    let report: AnalysisReport
    
    var body: some View {
        if report.academicInsights.isEmpty {
            ContentUnavailableView(
                "Bulgu Yok",
                systemImage: "doc.text.magnifyingglass",
                description: Text("Bu dönemde akademik bulgu bulunmuyor.")
            )
        } else {
            List {
                ForEach(report.academicInsights) { insight in
                    InsightRowView(insight: insight)
                }
            }
            .listStyle(.plain)
        }
    }
}

struct InsightRowView: View {
    let insight: AcademicInsight
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: evidenceIcon(insight.evidenceLevel))
                    .foregroundStyle(evidenceColor(insight.evidenceLevel))
                
                Text(insight.title)
                    .font(.headline)
                
                Spacer()
                
                Text(evidenceLabel(insight.evidenceLevel))
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(evidenceColor(insight.evidenceLevel).opacity(0.2))
                    .foregroundStyle(evidenceColor(insight.evidenceLevel))
                    .clipShape(Capsule())
            }
            
            Text(insight.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Text("💡 \(insight.actionableAdvice)")
                .font(.subheadline)
                .foregroundStyle(.blue)
            
            if !insight.citation.isEmpty {
                Text("📚 \(insight.citation)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
    
    private func evidenceIcon(_ level: AcademicFinding.EvidenceLevel) -> String {
        switch level {
        case .strong: return "checkmark.seal.fill"
        case .moderate: return "checkmark.circle.fill"
        case .weak: return "questionmark.circle.fill"
        case .theoretical: return "lightbulb.fill"
        }
    }
    
    private func evidenceColor(_ level: AcademicFinding.EvidenceLevel) -> Color {
        switch level {
        case .strong: return .green
        case .moderate: return .orange
        case .weak: return .red
        case .theoretical: return .purple
        }
    }
    
    private func evidenceLabel(_ level: AcademicFinding.EvidenceLevel) -> String {
        switch level {
        case .strong: return "Güçlü"
        case .moderate: return "Orta"
        case .weak: return "Zayıf"
        case .theoretical: return "Kuramsal"
        }
    }
}

// MARK: - Sleep Section
struct SleepSection: View {
    let report: AnalysisReport
    
    var body: some View {
        if let sleep = report.sleepCorrelation {
            VStack(alignment: .leading, spacing: 16) {
                // Correlation Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: correlationIcon(sleep.correlation))
                            .font(.title)
                            .foregroundStyle(correlationColor(sleep.correlation))
                        
                        VStack(alignment: .leading) {
                            Text("Uyku Korelasyonu")
                                .font(.headline)
                            Text(sleep.correlation)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundStyle(correlationColor(sleep.correlation))
                        }
                    }
                    
                    Text(sleep.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(correlationColor(sleep.correlation).opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // Sleep Metrics
                HStack(spacing: 16) {
                    SleepMetricCard(title: "Ort. Yatış", value: sleep.averageBedtime.formatted(date: .omitted, time: .shortened), icon: "moon.fill", color: .blue)
                    SleepMetricCard(title: "Ort. Uyanış", value: sleep.averageWakeTime.formatted(date: .omitted, time: .shortened), icon: "sun.max.fill", color: .orange)
                    SleepMetricCard(title: "Yatmadan Önce Ekran", value: "\(sleep.screenTimeBeforeBedMinutes) dk", icon: "iphone.gen3.radiowaves.left.and.right", color: sleep.screenTimeBeforeBedMinutes > 0 ? .red : .green)
                }
            }
            .padding(.horizontal)
        } else {
            ContentUnavailableView(
                "Uyku Verisi Yok",
                systemImage: "moon.zzz.fill",
                description: Text("HealthKit entegrasyonu ile uyku verileri analiz edilebilir.")
            )
        }
    }
    
    private func correlationIcon(_ correlation: String) -> String {
        if correlation.contains("Pozitif") { return "checkmark.circle.fill" }
        if correlation.contains("Negatif") { return "xmark.circle.fill" }
        return "questionmark.circle.fill"
    }
    
    private func correlationColor(_ correlation: String) -> Color {
        if correlation.contains("Pozitif") { return .green }
        if correlation.contains("Negatif") { return .red }
        return .gray
    }
}

struct SleepMetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}