import SwiftUI
import SwiftData

/// İzleme kaydı ekleme ekranı.
/// Sekme içinde (NavigationStack ile sarılı) veya sayfa (sheet) olarak açılabilir.
struct ModularDataEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \QuickTemplateModel.sortOrder) private var templates: [QuickTemplateModel]
    @Query(sort: \ScreenSession.startTime, order: .reverse) private var pastSessions: [ScreenSession]

    /// Sayfa olarak açıldıysa "İptal" düğmesi gösterilir ve kayıttan sonra kapanır.
    var isPresentedAsSheet: Bool = false
    /// Açılışta seçili gelecek çocuk (ör. ana sayfada seçili olan)
    var initialChildId: UUID? = nil
    var onFinished: (() -> Void)? = nil

    @ObservedObject private var router = AppRouter.shared
    @State private var selectedChildId: UUID?
    @State private var startTime = Date().addingTimeInterval(-30 * 60)
    @State private var endTime = Date()
    @State private var selectedCategory: ContentCategory = .tvCartoons
    @State private var specificContent = ""
    @State private var selectedDevice: DeviceType = .tv
    @State private var selectedContext: SessionContext = .regularRoutine
    @State private var coViewing = false
    @State private var parentNotes = ""
    @State private var isSaving = false
    @State private var showAddChild = false
    @State private var showSavedAlert = false
    @State private var appliedTemplateName: String?
    @State private var saveError: String?

    private var selectedChild: ChildProfile? {
        children.first(where: { $0.id == selectedChildId })
    }

    private var validationProblem: String? {
        SessionValidation.problem(start: startTime, end: endTime)
    }

    private var sessionRisk: RiskLevel {
        RiskLevel.combined(category: selectedCategory, context: selectedContext, coViewing: coViewing)
    }

    private var durationMinutes: Int {
        max(0, Int(endTime.timeIntervalSince(startTime) / 60))
    }

    var body: some View {
        Form {
            childSelectionSection
            if !templates.isEmpty { quickTemplatesSection }
            timeSelectionSection
            contentSelectionSection
            deviceSelectionSection
            contextSelectionSection
            coViewingSection
            notesSection
            saveButtonSection
        }
        .navigationTitle("İzleme Ekle")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isPresentedAsSheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { close() }
                }
            }
        }
        .onAppear { syncSelection(preferred: initialChildId ?? router.selectedChildId) }
        .onChange(of: children.map(\.id)) { _, _ in syncSelection(preferred: router.selectedChildId) }
        .onChange(of: router.selectedChildId) { _, newValue in
            // Ana sayfada başka çocuk seçilince, bu ekranda henüz yazı girilmediyse ona geç
            if specificContent.isEmpty, let newValue, children.contains(where: { $0.id == newValue }) {
                selectedChildId = newValue
            }
        }
        .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
        .sheet(isPresented: $showAddChild) {
            ChildProfileEditorView()
        }
        .alert("Kaydedildi", isPresented: $showSavedAlert) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("İzleme kaydı eklendi. Ana sayfada ve raporlarda görebilirsiniz.")
        }
    }

    // MARK: - Çocuk
    private var childSelectionSection: some View {
        Section {
            if children.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Henüz çocuk profili yok")
                        .font(.headline)
                    Text("Kayıt eklemek için önce bir çocuk profili oluşturun.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        showAddChild = true
                    } label: {
                        Label("Çocuk Ekle", systemImage: "person.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.vertical, 8)
            } else {
                Picker("Çocuk", selection: $selectedChildId) {
                    ForEach(children) { child in
                        Text("\(child.name) (\(child.ageText))")
                            .tag(child.id as UUID?)
                    }
                }
                .pickerStyle(.menu)
            }
        } header: {
            Label("Çocuk", systemImage: "person.2.fill")
        }
    }

    // MARK: - Hızlı şablonlar
    private var quickTemplatesSection: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(templates) { template in
                        Button {
                            applyTemplate(template)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Image(systemName: template.icon)
                                    Text(template.name)
                                        .font(.subheadline.weight(.semibold))
                                        .lineLimit(1)
                                }
                                Text(template.summary)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(10)
                            .frame(width: 190, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(appliedTemplateName == template.name ? Color.blue.opacity(0.15) : Color(.secondarySystemBackground))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(appliedTemplateName == template.name ? Color.blue : Color.clear, lineWidth: 1.5)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
            NavigationLink {
                QuickTemplatesSettingsView()
            } label: {
                Label("Şablonları düzenle", systemImage: "slider.horizontal.3")
                    .font(.subheadline)
            }
        } header: {
            Label("Hızlı Şablonlar", systemImage: "bolt.fill")
        } footer: {
            Text("Bir şablona dokunun; alanlar otomatik dolar, isterseniz değiştirip kaydedin.")
        }
    }

    // MARK: - Zaman
    private var timeSelectionSection: some View {
        Section {
            DatePicker("Başlangıç", selection: $startTime, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                .onChange(of: startTime) { _, newValue in
                    if newValue >= endTime {
                        endTime = newValue.addingTimeInterval(30 * 60)
                    }
                }

            DatePicker("Bitiş", selection: $endTime, in: ...Date().addingTimeInterval(5 * 60), displayedComponents: [.date, .hourAndMinute])
                .onChange(of: endTime) { _, newValue in
                    if newValue <= startTime {
                        startTime = newValue.addingTimeInterval(-30 * 60)
                    }
                }

            HStack {
                Label("Süre", systemImage: "clock.fill")
                Spacer()
                Text("\(durationMinutes) dk")
                    .fontWeight(.semibold)
                    .foregroundStyle(durationColor)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([10, 15, 20, 30, 45, 60], id: \.self) { minutes in
                        Button("\(minutes) dk") {
                            // Süre, şu ana kadar biten bir izleme olarak ayarlanır
                            let proposedEnd = startTime.addingTimeInterval(TimeInterval(minutes * 60))
                            if proposedEnd > Date() {
                                endTime = Date()
                                startTime = endTime.addingTimeInterval(-TimeInterval(minutes * 60))
                            } else {
                                endTime = proposedEnd
                            }
                        }
                        .buttonStyle(.bordered)
                        .font(.caption)
                    }
                }
                .padding(.vertical, 4)
            }
        } header: {
            Label("Zaman", systemImage: "clock.arrow.circlepath")
        } footer: {
            if let validationProblem {
                Text(validationProblem).foregroundStyle(.red)
            } else {
                Text("Hızlı süre düğmeleri bitiş saatini başlangıca göre ayarlar; ileri bir saate denk gelirse izleme şimdi bitmiş sayılır.")
            }
        }
    }

    private var durationColor: Color {
        if durationMinutes <= 30 { return .green }
        else if durationMinutes <= 60 { return .orange }
        else { return .red }
    }

    // MARK: - İçerik
    private var contentSelectionSection: some View {
        Section {
            CategoryGrid(selection: $selectedCategory)

            TextField("İçerik adı (ör. Niloya, 5. bölüm)", text: $specificContent)

            if !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(suggestions, id: \.self) { title in
                            Button(title) {
                                specificContent = title
                            }
                            .buttonStyle(.bordered)
                            .font(.caption)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: selectedCategory.riskLevel.icon)
                Text("İçerik riski: \(selectedCategory.riskLevel.rawValue)")
                    .font(.caption)
                Spacer()
                if selectedCategory.requiresCoViewing {
                    Label("Birlikte izleme önerilir", systemImage: "eye.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
            .foregroundStyle(selectedCategory.riskLevel.color)
        } header: {
            Label("İçerik", systemImage: "film.fill")
        } footer: {
            if selectedCategory == .freeYouTube {
                Text("Okul öncesi çocuklar için denetimsiz video platformları önerilmez. YouTube Kids'te “Yalnızca onaylı içerik” modunu kullanabilirsiniz.")
                    .foregroundStyle(.red)
            }
        }
    }

    /// Önceki kayıtlardan ve sık izlenen içeriklerden öneriler
    private var suggestions: [String] {
        let defaults: [String]
        switch selectedCategory {
        case .tvCartoons, .controlledNetflix, .controlledYouTubeKids:
            defaults = ["Niloya", "Pepee", "Rafadan Tayfa", "Kukuli", "Ege ile Gaga", "Bluey"]
        case .audiobooks:
            defaults = ["Sesli hikâye", "Masal", "Çocuk şarkıları"]
        default:
            defaults = []
        }
        var seen = Set<String>()
        var recent: [String] = []
        for session in pastSessions where session.contentCategory == selectedCategory {
            let title = session.specificContent.trimmingCharacters(in: .whitespaces)
            if !title.isEmpty, seen.insert(title.lowercased()).inserted {
                recent.append(title)
            }
            if recent.count >= 6 { break }
        }
        let pool = recent + defaults.filter { !seen.contains($0.lowercased()) }
        let query = specificContent.trimmingCharacters(in: .whitespaces).lowercased()
        if query.isEmpty { return Array(pool.prefix(6)) }
        return Array(pool.filter { $0.lowercased().contains(query) && $0.lowercased() != query }.prefix(6))
    }

    // MARK: - Cihaz
    private var deviceSelectionSection: some View {
        Section {
            DeviceChips(selection: $selectedDevice)
        } header: {
            Label("Cihaz", systemImage: "rectangle.on.rectangle")
        }
    }

    // MARK: - Bağlam
    private var contextSelectionSection: some View {
        Section {
            Picker(selection: $selectedContext) {
                ForEach(SessionContext.allCases, id: \.self) { context in
                    Label(context.displayName, systemImage: context.icon)
                        .tag(context)
                }
            } label: {
                Text("Ekran neden verildi?")
            }
            .pickerStyle(.navigationLink)

            HStack(spacing: 6) {
                Image(systemName: sessionRisk.icon)
                Text("Bu kaydın riski: \(sessionRisk.rawValue)")
                    .font(.caption)
                Spacer()
                if selectedContext.isInstrumentalUse {
                    Label("Ebeveyn meşgulken", systemImage: "hourglass")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .foregroundStyle(sessionRisk.color)

            if !contextGuidance.isEmpty {
                Text(contextGuidance)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        } header: {
            Label("Durum", systemImage: "questionmark.circle.fill")
        }
    }

    private var contextGuidance: String {
        switch selectedContext {
        case .childSick:
            return "Hastalık günlerinde esneklik normaldir. Kısa bloklar, sakin içerik ve yatmadan en az 1 saat önce ekransız zaman önerilir."
        case .childTired:
            return "Yorgun çocukta hızlı tempolu içerik huzursuzluğu artırabilir. Sakin müzik, sesli hikâye veya kucakta kitap daha uygun olabilir."
        case .tantrum:
            return "Öfke anında ekranla sakinleştirmek, çocuğun kendi duygusunu düzenlemeyi öğrenmesini zorlaştırabilir (Radesky ve ark., 2023). Önce birlikte sakinleşmeyi deneyin."
        case .parentBusyCooking, .parentBusyCleaning, .parentBreak, .parentShower:
            return "Başlamadan sınırı söyleyin: “Ben yemeği hazırlarken 20 dakika izleyebilirsin, sonra birlikte masayı kuracağız.”"
        default:
            return ""
        }
    }

    // MARK: - Birlikte izleme
    private var coViewingSection: some View {
        Section {
            Toggle("Bir yetişkinle birlikte izlendi", isOn: $coViewing)
            if coViewing {
                Label("Birlikte izleme ve sohbet öğrenmeyi destekler", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        } header: {
            Label("Birlikte İzleme", systemImage: "eye.fill")
        } footer: {
            Text("Ekrandakini çocukla konuşmak ve soru sormak, okul öncesi çocukların videodan öğrenmesini destekler (Strouse ve ark., 2013). Birlikte izleme işaretlenince kaydın riski bir kademe düşer.")
        }
    }

    // MARK: - Notlar
    private var notesSection: some View {
        Section {
            TextField("Notlar (isteğe bağlı)", text: $parentNotes, axis: .vertical)
                .lineLimit(3...6)
        } header: {
            Label("Notlar", systemImage: "note.text")
        }
    }

    // MARK: - Kaydet
    private var saveButtonSection: some View {
        Section {
            Button {
                saveSession()
            } label: {
                HStack {
                    Spacer()
                    if isSaving {
                        ProgressView().padding(.trailing, 8)
                    }
                    Text("İzlemeyi Kaydet")
                        .fontWeight(.semibold)
                    Spacer()
                }
            }
            .disabled(selectedChild == nil || specificContent.trimmingCharacters(in: .whitespaces).isEmpty || validationProblem != nil || isSaving)
            .buttonStyle(.borderedProminent)
            .listRowBackground(Color.clear)
        } footer: {
            if specificContent.trimmingCharacters(in: .whitespaces).isEmpty {
                Text("Kaydetmek için içerik adını yazın.")
            }
        }
    }

    // MARK: - Yardımcılar
    /// Seçili çocuk yoksa veya silindiyse tercih edilen (yoksa ilk) çocuğa geçer.
    private func syncSelection(preferred: UUID?) {
        if let current = selectedChildId, children.contains(where: { $0.id == current }) { return }
        if let preferred, children.contains(where: { $0.id == preferred }) {
            selectedChildId = preferred
        } else {
            selectedChildId = children.first?.id
        }
    }

    private func applyTemplate(_ template: QuickTemplateModel) {
        let now = Date()
        let duration = TimeInterval(max(1, template.durationMinutes) * 60)
        if let hour = template.startHour,
           var start = Calendar.current.date(bySettingHour: hour, minute: template.startMinute ?? 0, second: 0, of: now) {
            // Saat henüz gelmediyse dünkü izleme kabul edilir
            if start.addingTimeInterval(duration) > now {
                start = Calendar.current.date(byAdding: .day, value: -1, to: start) ?? start
            }
            startTime = start
            endTime = start.addingTimeInterval(duration)
        } else {
            endTime = now
            startTime = now.addingTimeInterval(-duration)
        }
        selectedCategory = template.category
        selectedContext = template.context
        selectedDevice = template.device
        coViewing = template.coViewing
        if !template.contentTitle.isEmpty {
            specificContent = template.contentTitle
        }
        appliedTemplateName = template.name
    }

    private func resetForm() {
        startTime = Date().addingTimeInterval(-30 * 60)
        endTime = Date()
        specificContent = ""
        parentNotes = ""
        coViewing = false
        selectedContext = .regularRoutine
        appliedTemplateName = nil
    }

    private func close() {
        if let onFinished { onFinished() } else { dismiss() }
    }

    private func saveSession() {
        guard let child = selectedChild, validationProblem == nil else { return }
        isSaving = true

        let title = specificContent.trimmingCharacters(in: .whitespacesAndNewlines)
        let session = ScreenSession(
            startTime: startTime,
            endTime: endTime,
            contentCategory: selectedCategory,
            specificContent: title,
            deviceType: selectedDevice,
            context: selectedContext,
            coViewing: coViewing,
            parentNotes: parentNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            childId: child.id
        )
        modelContext.insert(session)
        do {
            try modelContext.save()
            router.selectedChildId = child.id
            isSaving = false
            if isPresentedAsSheet {
                close()
            } else {
                resetForm()
                showSavedAlert = true
            }
        } catch {
            modelContext.delete(session)
            isSaving = false
            saveError = "İzleme kaydedilemedi: \(error.localizedDescription)"
        }
    }
}