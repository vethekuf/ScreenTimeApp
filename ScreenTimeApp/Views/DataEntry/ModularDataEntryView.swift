import SwiftUI
import SwiftData

struct ModularDataEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var children: [ChildProfile]
    
    @State private var selectedChild: ChildProfile?
    @State private var startTime = Date().addingTimeInterval(-30 * 60)
    @State private var endTime = Date()
    @State private var selectedCategory: ContentCategory = .tvCartoons
    @State private var specificContent = ""
    @State private var selectedDevice: DeviceType = .iPhone
    @State private var selectedContext: SessionContext = .regularRoutine
    @State private var coViewing = false
    @State private var parentNotes = ""
    @State private var showContentSearch = false
    @State private var contentSuggestions: [ContentSuggestion] = []
    @State private var showQuickTemplates = false
    @State private var isAnalyzing = false
    @State private var analysisResult: ContentRatingData?
    @State private var showAnalysis = false
    
    private var contentAnalysisService: ContentAnalysisService {
        ContentAnalysisService(modelContext: modelContext)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Child Selection
                childSelectionSection
                
                // Time Selection Module
                timeSelectionSection
                
                // Content Selection Module
                contentSelectionSection
                
                // Device Selection Module
                deviceSelectionSection
                
                // Context Selection Module
                contextSelectionSection
                
                // Co-viewing Toggle
                coViewingSection
                
                // Notes
                notesSection
                
                // Quick Templates
                quickTemplatesSection
                
                // Analysis Preview
                if let analysis = analysisResult {
                    analysisPreviewSection(analysis)
                }
                
                // Save Button
                saveButtonSection
            }
            .navigationTitle("İzleme Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
            }
            .onAppear {
                selectedChild = children.first
                loadContentSuggestions()
            }
        }
    
    // MARK: - Child Selection
    private var childSelectionSection: some View {
        Section {
            if children.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Henüz çocuk profili yok")
                        .font(.headline)
                    Text("Önce 'Çocuk Profilleri' sayfasından çocuk ekleyin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    NavigationLink("Çocuk Ekle") {
                        ChildProfileEditorView()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.vertical, 8)
            } else {
                Picker("Çocuk", selection: $selectedChild) {
                    ForEach(children) { child in
                        Text("\(child.name) (\(child.age) yaş)")
                            .tag(child as ChildProfile?)
                    }
                }
                .pickerStyle(.menu)
            }
        } header: {
            Label("Çocuk Seçimi", systemImage: "person.2.fill")
        }
    }
    
    // MARK: - Time Selection Module
    private var timeSelectionSection: some View {
        Section {
            DatePicker(
                "Başlangıç",
                selection: $startTime,
                displayedComponents: [.date, .hourAndMinute]
            )
            .onChange(of: startTime) { _, newValue in
                if newValue > endTime {
                    endTime = newValue.addingTimeInterval(30 * 60)
                }
            }
            
            DatePicker(
                "Bitiş",
                selection: $endTime,
                displayedComponents: [.date, .hourAndMinute]
            )
            .onChange(of: endTime) { _, newValue in
                if newValue < startTime {
                    startTime = newValue.addingTimeInterval(-30 * 60)
                }
            }
            
            HStack {
                Label("Süre", systemImage: "clock.fill")
                Spacer()
                Text("\(Int(endTime.timeIntervalSince(startTime) / 60)) dk")
                    .fontWeight(.semibold)
                    .foregroundStyle(durationColor)
            }
            
            // Quick time buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([10, 15, 20, 30, 45, 60], id: \.self) { minutes in
                        Button("\(minutes) dk") {
                            endTime = startTime.addingTimeInterval(TimeInterval(minutes * 60))
                        }
                        .buttonStyle(.bordered)
                        .font(.caption)
                    }
                }
                .padding(.vertical, 4)
            }
        } header: {
            Label("Zaman Dilimi", systemImage: "clock.arrow.circlepath")
        } footer: {
            if endTime < startTime {
                Text("Bitiş saati başlangıçtan önce olamaz")
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
    
    private var durationColor: Color {
        let minutes = Int(endTime.timeIntervalSince(startTime) / 60)
        if minutes <= 30 { return .green }
        else if minutes <= 45 { return .orange }
        else { return .red }
    }
    
    // MARK: - Content Selection Module
    private var contentSelectionSection: some View {
        Section {
            // Category Picker
            Picker("İçerik Türü", selection: $selectedCategory) {
                ForEach(ContentCategory.allCases) { category in
                    Label(category.rawValue, systemImage: category.icon)
                        .tag(category)
                }
            }
            .pickerStyle(.menu)
            
            // Specific Content with Search
            HStack {
                TextField("İçerik adı (ör: Niloya - Bölüm 5)", text: $specificContent)
                    .onChange(of: specificContent) { _, newValue in
                        if newValue.count >= 2 {
                            searchContent(query: newValue)
                        }
                    }
                
                if !specificContent.isEmpty {
                    Button {
                        showContentSearch = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                }
            }
            
            // Suggestions
            if !contentSuggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(contentSuggestions) { suggestion in
                            Button(suggestion.title) {
                                specificContent = suggestion.title
                                if let cat = suggestion.category {
                                    selectedCategory = cat
                                }
                                contentSuggestions = []
                            }
                            .buttonStyle(.bordered)
                            .font(.caption)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            
            // Risk Indicator
            HStack {
                Image(systemName: selectedCategory.riskLevel == .high ? "exclamationmark.triangle.fill" : 
                        selectedCategory.riskLevel == .medium ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                Text(selectedCategory.riskLevel.rawValue + " Risk")
                    .font(.caption)
                Spacer()
                if selectedCategory.requiresCoViewing {
                    Label("Birlikte izleme önerilir", systemImage: "eye.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
            .foregroundStyle(riskColor)
        } header: {
            Label("İçerik Seçimi", systemImage: "film.fill")
        } footer: {
            if selectedCategory == .freeYouTube {
                Text("⚠️ Serbest YouTube 4-5 yaş için önerilmez. YouTube Kids 'Onaylanan İçerik' modunu kullanın.")
                    .foregroundStyle(.red)
            }
        }
    
    private func riskColor(for category: ContentCategory = ContentCategory.tvCartoons) -> Color {
        switch category.riskLevel {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        case .unknown: return .gray
        }
    }
    
    private var riskColor: Color {
        riskColor(for: selectedCategory)
    }
    
    // MARK: - Device Selection Module
    private var deviceSelectionSection: some View {
        Section {
            Picker("Cihaz", selection: $selectedDevice) {
                ForEach(DeviceType.allCases) { device in
                    Label(device.rawValue, systemImage: device.icon)
                        .tag(device)
                }
            }
            .pickerStyle(.segmented)
            
            // Quick device buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(DeviceType.allCases) { device in
                        Button {
                            selectedDevice = device
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: device.icon)
                                    .font(.title2)
                                Text(device.rawValue)
                                    .font(.caption2)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.bordered)
                        .foregroundStyle(selectedDevice == device ? .white : .primary)
                        .background(selectedDevice == device ? Color.accentColor : Color.clear)
                    }
                }
                .padding(.vertical, 4)
            }
        } header: {
            Label("Cihaz", systemImage: "iphone.gen3.radiowaves.left.and.right")
        }
    }
    
    // MARK: - Context Selection Module
    private var contextSelectionSection: some View {
        Section {
            Picker("Bağlam/Neden", selection: $selectedContext) {
                ForEach(SessionContext.allCases) { context in
                    Text(context.rawValue)
                        .tag(context)
                }
            }
            .pickerStyle(.menu)
            
            // Context risk indicator
            HStack {
                Image(systemName: contextRiskIcon)
                Text("Risk: \(selectedContext.riskLevel.rawValue)")
                    .font(.caption)
                Spacer()
                if selectedContext.isInstrumentalUse {
                    Label("Araçsal Kullanım", systemImage: "wrench.and.screwdriver.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .foregroundStyle(contextRiskColor)
            
            // Context-specific guidance
            if selectedContext.riskLevel == .high {
                Text(contextGuidance)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .padding(.top, 4)
            }
        } header: {
            Label("Bağlam", systemImage: "questionmark.circle.fill")
        }
    
    private var contextRiskIcon: String {
        switch selectedContext.riskLevel {
        case .high: return "exclamationmark.triangle.fill"
        case .medium: return "exclamationmark.circle.fill"
        case .low: return "checkmark.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }
    
    private var contextRiskColor: Color {
        switch selectedContext.riskLevel {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        case .unknown: return .gray
        }
    }
    
    private var contextGuidance: String {
        switch selectedContext {
        case .childSick:
            return "💡 Hasta günde planlı esneklik: 20-30 dk bloklar, 19:00 son ekran, ertesi gün normal rutine dön."
        case .childTired:
            return "💡 Yorgun çocukta ekran yerine fizyolojik sıfırlama (su, ağır iş, nefes) → sesli kitap/oyun tercih edin."
        case .tantrum:
            return "⚠️ Öfke nöbeti sırasında ekran vermek 'dijital emzik' riski yaratır. Sınır koyun, seçenek sunun."
        case .parentBusyCooking, .parentBusyCleaning, .parentBreak, .parentShower:
            return "💡 'Şimdi yemek yapıyorum, tablet 20 dk sende. Bitince birlikte masayı kurarız.' scripti kullanın."
        default:
            return ""
        }
    }
    
    // MARK: - Co-viewing Section
    private var coViewingSection: some View {
        Section {
            Toggle("Birlikte İzleme (Co-viewing)", isOn: $coViewing)
            
            if coViewing {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Birlikte izleme riski azaltır, öğrenmeyi artırır")
                        .font(.caption)
                    Spacer()
                }
                .foregroundStyle(.green)
            }
        } header: {
            Label("Birlikte İzleme", systemImage: "eye.fill")
        } footer: {
            Text("AAP önerisi: 4-5 yaş için co-viewing öğrenmeyi %20 artırır (Taylor et al., 2024).")
                .font(.caption)
        }
    }
    
    // MARK: - Notes Section
    private var notesSection: some View {
        Section {
            TextField("Notlar (isteğe bağlı)", text: $parentNotes, axis: .vertical)
                .lineLimit(3...6)
        } header: {
            Label("Notlar", systemImage: "note.text")
        }
    }
    
    // MARK: - Quick Templates
    private var quickTemplatesSection: some View {
        Section {
            Button {
                showQuickTemplates = true
            } label: {
                Label("Hızlı Şablonlar", systemImage: "bolt.fill")
                    .foregroundStyle(.blue)
            }
            
            if !recentTemplates.isEmpty {
                ForEach(recentTemplates.prefix(3)) { template in
                    Button {
                        applyTemplate(template)
                    } label: {
                        HStack {
                            Image(systemName: template.icon)
                            VStack(alignment: .leading) {
                                Text(template.name)
                                Text(template.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        } header: {
            Label("Hızlı Giriş", systemImage: "bolt.fill")
        }
    }
    
    private var recentTemplates: [QuickTemplate] {
        [
            QuickTemplate(name: "Akşam Rutini", description: "17:45-18:15, TRT Çocuk, Co-viewing", icon: "sunset.fill", category: .tvCartoons, context: .regularRoutine),
            QuickTemplate(name: "Yemek Yaparken", description: "20 dk, YouTube Kids Onaylı, Co-viewing", icon: "frying.pan.fill", category: .controlledYouTubeKids, context: .parentBusyCooking),
            QuickTemplate(name: "Hasta Günü", description: "3x20 dk blok, 19:00 son, Sesli kitap", icon: "cross.case.fill", category: .audiobooks, context: .childSick),
            QuickTemplate(name: "Hafta Sonu Sabah", description: "07:30-08:10, Sıralı izleme", icon: "sunrise.fill", category: .tvCartoons, context: .weekendMorning),
        ]
    }
    
    // MARK: - Analysis Preview
    private func analysisPreviewSection(_ analysis: ContentRatingData) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Uygunluk: \(analysis.appropriatenessScore)/100")
                        .fontWeight(.semibold)
                    Spacer()
                    Text(analysis.educationalValue.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(educationalValueColor(analysis.educationalValue))
                        .clipShape(Capsule())
                }
                
                if !analysis.flags.isEmpty {
                    Text("⚠️ Bayraklar: \(analysis.flags.map(\.rawValue).joined(separator: ", "))")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                
                Text("Önerilen Yaş: \(analysis.recommendedAgeRange)")
                    .font(.caption)
                
                if analysis.coViewingRequired {
                    Label("Birlikte izleme GEREKLİ", systemImage: "eye.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                
                Button("Detaylı Analiz") {
                    showAnalysis = true
                }
                .buttonStyle(.borderedProminent)
                .font(.caption)
            }
            .padding(.vertical, 4)
        } header: {
            Label("İçerik Analizi", systemImage: "magnifyingglass.circle.fill")
        }
    }
    
    private func educationalValueColor(_ value: ContentRating.EducationalValue) -> Color {
        switch value {
        case .high: return .green
        case .medium: return .orange
        case .low: return .red
        case .none: return .gray
        }
    }
    
    // MARK: - Save Button
    private var saveButtonSection: some View {
        Section {
            Button {
                saveSession()
            } label: {
                HStack {
                    Spacer()
                    if isAnalyzing {
                        ProgressView()
                            .padding(.trailing, 8)
                    }
                    Text("İzlemeyi Kaydet")
                        .fontWeight(.semibold)
                    Spacer()
                }
            }
            .disabled(selectedChild == nil || specificContent.isEmpty || endTime <= startTime)
            .buttonStyle(.borderedProminent)
            .listRowBackground(Color.clear)
        }
    }
    
    // MARK: - Helpers
    private func loadContentSuggestions() {
        // Load from local database or generate defaults
        contentSuggestions = [
            ContentSuggestion(title: "Niloya", category: .tvCartoons),
            ContentSuggestion(title: "Ege ile Gaga", category: .scienceVideos),
            ContentSuggestion(title: "MentalUP", category: .educationalApps),
            ContentSuggestion(title: "Satranç", category: .chessApps),
            ContentSuggestion(title: "El Yazısı", category: .writingApps),
            ContentSuggestion(title: "TRT Çocuk Kitaplık", category: .audiobooks),
        ]
    }
    
    private func searchContent(query: String) {
        // Simulate search - in real app would call API
        contentSuggestions = [
            ContentSuggestion(title: "\(query) - Bölüm 1", category: selectedCategory),
            ContentSuggestion(title: "\(query) - Bölüm 2", category: selectedCategory),
        ]
    }
    
    private func applyTemplate(_ template: QuickTemplate) {
        startTime = Calendar.current.date(from: DateComponents(hour: 17, minute: 45)) ?? Date()
        endTime = startTime.addingTimeInterval(30 * 60)
        selectedCategory = template.category
        specificContent = template.description
        selectedContext = template.context
        coViewing = true
    }
    
    private func saveSession() {
        guard let child = selectedChild else { return }
        
        isAnalyzing = true
        
        // Create session
        let session = ScreenSession(
            startTime: startTime,
            endTime: endTime,
            contentCategory: selectedCategory,
            specificContent: specificContent,
            deviceType: selectedDevice,
            context: selectedContext,
            coViewing: coViewing,
            parentNotes: parentNotes,
            childId: child.id
        )
        
        // Analyze content in background using ContentAnalysisService
        Task {
            let rating = await contentAnalysisService.analyzeContent(
                category: selectedCategory,
                title: specificContent,
                childAge: selectedChild?.age ?? 4
            )
            
            await MainActor.run {
                session.contentRating = rating
                modelContext.insert(session)
                try? modelContext.save()
                isAnalyzing = false
                dismiss()
            }
        }
    }
}

// MARK: - Supporting Types
struct ContentSuggestion: Identifiable {
    let id = UUID()
    let title: String
    let category: ContentCategory?
}

struct QuickTemplate: Identifiable {
    let id = UUID()
    let name: String
    let description: String
    let icon: String
    let category: ContentCategory
    let context: SessionContext
}