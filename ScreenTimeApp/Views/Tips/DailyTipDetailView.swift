import SwiftUI

struct DailyTipDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let tip: DailyTip
    @State private var showCitation = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Category Badge
                    HStack {
                        Text(tip.category.rawValue)
                            .font(.caption)
                            .fontWeight(.medium)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(categoryColor(tip.category).opacity(0.2))
                            .foregroundStyle(categoryColor(tip.category))
                            .clipShape(Capsule())
                        
                        Spacer()
                        
                        Text(tip.targetAgeRange)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    // Main Message
                    Text(tip.message)
                        .font(.body)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Divider()
                    
                    // Evidence Info
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: evidenceIcon(tip.evidenceLevel))
                                .foregroundStyle(evidenceColor(tip.evidenceLevel))
                            
                            Text("Kanıt Gücü: \(evidenceLabel(tip.evidenceLevel))")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(evidenceColor(tip.evidenceLevel))
                        }
                        
                        Button {
                            showCitation = true
                        } label: {
                            HStack {
                                Image(systemName: "doc.text.magnifyingglass")
                                Text("Kaynak Göster")
                                    .fontWeight(.medium)
                            }
                            .font(.subheadline)
                            .foregroundStyle(.blue)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        Button {
                            markAsRead()
                            dismiss()
                        } label: {
                            Text("Anladım, Uygulayacağım")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        
                        Button("Daha Sonra Hatırlat") {
                            // Would reschedule notification
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                }
                .padding()
            }
            .navigationTitle("Günlük İpucu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .sheet(isPresented: $showCitation) {
                CitationDetailView(citation: tip.citation, evidenceLevel: tip.evidenceLevel)
            }
        }
    }
    
    private func markAsRead() {
        tip.isRead = true
        tip.shownAt = Date()
        try? modelContext.save()
    }
    
    private func categoryColor(_ category: DailyTip.TipCategory) -> Color {
        switch category {
        case .sleep: return .blue
        case .development: return .green
        case .behavior: return .red
        case .content: return .purple
        case .coViewing: return .orange
        case .transition: return .cyan
        case .limits: return .orange
        case .instrumentalUse: return .orange
        case .siblingDynamics: return .pink
        case .parentConsistency: return .blue
        case .digitalPacifier: return .red
        case .cognitiveDevelopment: return .purple
        case .emotionalRegulation: return .pink
        case .physicalActivity: return .green
        case .general: return .blue
        }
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
        case .strong: return "Güçlü (RCT/Meta-analiz)"
        case .moderate: return "Orta (Kohort/Kesitsel)"
        case .weak: return "Zayıf (Uzman/Küçük Örneklem)"
        case .theoretical: return "Kuramsal/Mekanistik"
        }
    }
}

struct CitationDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let citation: String
    let evidenceLevel: AcademicFinding.EvidenceLevel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: evidenceIcon(evidenceLevel))
                            .foregroundStyle(evidenceColor(evidenceLevel))
                        Text("Kanıt Gücü: \(evidenceLabel(evidenceLevel))")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(evidenceColor(evidenceLevel))
                    }
                    .padding()
                    .background(evidenceColor(evidenceLevel).opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    Text("Kaynak Bilgisi")
                        .font(.headline)
                    
                    Text(citation)
                        .font(.body)
                        .textSelection(.enabled)
                    
                    Divider()
                    
                    Text("Bu kaynak, uygulamanın akademik veritabanından (AAP, WHO, HSGM, TÜBİTAK, TRT, Academic Journals) elde edilmiştir.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Kaynak Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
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
        case .strong: return "Güçlü (RCT/Meta-analiz)"
        case .moderate: return "Orta (Kohort/Kesitsel)"
        case .weak: return "Zayıf (Uzman/Küçük Örneklem)"
        case .theoretical: return "Kuramsal/Mekanistik"
        }
    }
}