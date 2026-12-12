import SwiftUI
import SwiftData

/// Ekran kaydı ekleme ekranı.
/// Sekme içinde (RecordEntryView, NavigationStack ile sarılı) veya sayfa (sheet) olarak açılabilir.
/// Varsayılanlarla 3 dokunuşta kayıt: süre → tür → Kaydet.
struct ModularDataEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appSettings: AppSettingsManager
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \QuickTemplateModel.sortOrder) private var templates: [QuickTemplateModel]
    @Query(sort: \ScreenSession.startTime, order: .reverse) private var pastSessions: [ScreenSession]
    @Query private var dayMarks: [ScreenFreeDayMark]

    /// Sayfa olarak açıldıysa "İptal" düğmesi gösterilir ve kayıttan sonra kapanır.
    private let isPresentedAsSheet: Bool
    /// Açılışta seçili gelecek çocuk (ör. Bugün'de seçili olan)
    private let initialChildId: UUID?
    /// Sayaç / hızlı kayıttan gelen ön doldurma
    private let prefill: SessionPrefill?
    private let onFinished: (() -> Void)?

    @ObservedObject private var router = AppRouter.shared
    @AppStorage("record.detailsExpanded") private var detailsExpanded = false

    @State private var selectedChildId: UUID?
    @State private var startTime = Date().addingTimeInterval(-30 * 60)
    @State private var endTime = Date()
    @State private var timesTouched = false
    @State private var showTimeEditor = false
    @State private var selectedCategory: ContentCategory = .tvCartoons
    @State private var specificContent = ""
    @State private var selectedDevice: DeviceType = .tv
    @State private var selectedContext: SessionContext = .regularRoutine
    @State private var coViewing = false
    @State private var parentNotes = ""
    @State private var place: ScreenPlace?
    @State private var duringMeal = false
    @State private var reason: ScreenReason?
    @State private var nearBedtime = false
    @State private var nearBedtimeEdited = false
    @State private var isSaving = false
    @State private var showAddChild = false
    @State private var appliedTemplateName: String?
    @State private var saveError: String?
    @State private var didApplyInitial = false
    @State private var showMarkedDayConfirm = false
    @State private var toast: UndoToastData?
    @State private var lastSaved: ScreenSession?
    @State private var promptSession: ScreenSession?
    @State private var closeAfterPrompt = false

    static let durationChoices = [10, 15, 20, 30, 45, 60]

    init(isPresentedAsSheet: Bool = false,
         initialChildId: UUID? = nil,
         prefill: SessionPrefill? = nil,
         onFinished: (() -> Void)? = nil) {
        self.isPresentedAsSheet = isPresentedAsSheet
        self.initialChildId = initialChildId
        self.prefill = prefill
        self.onFinished = onFinished
    }

    // MARK: - Türetilen değerler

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

    private var trimmedTitle: String {
        specificContent.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var autoNearBedtime: Bool {
        SessionContextFields.isNearBedtime(start: startTime, end: endTime, bedtimeMinuteOfDay: selectedChild?.bedtimeMinuteOfDay)
    }

    private var nearBedtimeValue: Bool {
        nearBedtimeEdited ? nearBedtime : autoNearBedtime
    }

    /// Kaydın düştüğü günlerden biri ekransız gün olarak işaretli mi?
    private var hitsMarkedDay: Bool {
        guard let id = selectedChildId else { return false }
        let calendar = Calendar.current
        return dayMarks.contains { mark in
            mark.childId == id &&
            (calendar.isDate(mark.day, inSameDayAs: startTime) || calendar.isDate(mark.day, inSameDayAs: endTime))
        }
    }

    private var screenTitle: String {
        isPresentedAsSheet ? "Ekran Kaydı" : "Kayıt Ekle"
    }

    private var countsTowardLimit: Bool {
        !(reason == .videoCall && (selectedChild?.ageInMonths ?? 999) < 24)
    }

    // MARK: - Görünüm

    var body: some View {
        Form {
            childSelectionSection
            if !children.isEmpty {
                if !templates.isEmpty { quickTemplatesSection }
                timeSelectionSection
                contentSelectionSection
                deviceSelectionSection
                coViewingSection
                detailsSection
                saveButtonSection
            }
        }
        .navigationTitle(screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isPresentedAsSheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { close() }
                }
            }
        }
        .overlay(alignment: .bottom) {
            UndoToast(data: $toast) { undoLast() }
        }
        .onAppear { applyInitialIfNeeded() }
        .onChange(of: children.map(\.id)) { _, _ in syncSelection(preferred: router.selectedChildId) }
        .onChange(of: router.selectedChildId) { _, newValue in
            // Bugün'de başka çocuk seçilince, bu ekranda henüz yazı girilmediyse ona geç
            if !isPresentedAsSheet, specificContent.isEmpty, let newValue, children.contains(where: { $0.id == newValue }) {
                selectedChildId = newValue
            }
        }
        .onChange(of: selectedChildId) { _, _ in
            nearBedtimeEdited = false
            if !timesTouched && prefill == nil { applyDefaultTimes() }
        }
        .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
        .confirmationDialog("Bugün ekransız gün olarak işaretli", isPresented: $showMarkedDayConfirm, titleVisibility: .visible) {
            Button("Kaydı Ekle") { saveSession() }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Bu ekran kaydını eklerseniz işaret kaldırılır.")
        }
        .sheet(isPresented: $showAddChild) {
            ChildProfileEditorView()
        }
        .sheet(item: $promptSession, onDismiss: {
            if closeAfterPrompt {
                closeAfterPrompt = false
                close()
            }
        }) { session in
            AfterScreenPromptView(session: session,
                                  childAgeMonths: selectedChild?.ageInMonths,
                                  onNeverAsk: { appSettings.askAfterScreen = false },
                                  onFinished: { activity in
                                      promptSession = nil
                                      if let activity, !isPresentedAsSheet {
                                          toast = UndoToastData(message: activity.displayTitle + " kaydedildi", undoTitle: nil)
                                      }
                                  })
                .presentationDetents([.medium, .large])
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
            } else if children.count >= 2 {
                RecordChildPicker(children: children, selection: $selectedChildId)
            } else if let child = selectedChild {
                Label("\(child.name) (\(child.ageText))", systemImage: child.avatarName)
            }
        } header: {
            Text("Çocuk")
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
        }
    }

    // MARK: - Süre
    private var timeSelectionSection: some View {
        Section {
            RecordChipGrid(minimumWidth: 72) {
                ForEach(Self.durationChoices, id: \.self) { minutes in
                    RecordChip(title: RecordFormat.chipTitle(minutes: minutes),
                               isSelected: durationMinutes == minutes && !showTimeEditor,
                               tint: .blue) {
                        setDuration(minutes)
                    }
                    .accessibilityLabel(Text("\(minutes) dakika"))
                }
                RecordChip(title: "Başka", isSelected: showTimeEditor, tint: .blue) {
                    withAnimation { showTimeEditor = true }
                }
            }

            HStack {
                Text(timeSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(durationText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(durationColor)
            }

            DisclosureGroup("Saati değiştir", isExpanded: $showTimeEditor) {
                DatePicker("Başlangıç", selection: $startTime, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    .onChange(of: startTime) { _, newValue in
                        timesTouched = true
                        if newValue >= endTime {
                            endTime = min(Date(), newValue.addingTimeInterval(30 * 60))
                        }
                    }
                DatePicker("Bitiş", selection: $endTime, in: ...Date().addingTimeInterval(5 * 60), displayedComponents: [.date, .hourAndMinute])
                    .onChange(of: endTime) { _, newValue in
                        timesTouched = true
                        if newValue <= startTime {
                            startTime = newValue.addingTimeInterval(-30 * 60)
                        }
                    }
            }
        } header: {
            Text("Ne kadar sürdü?")
        } footer: {
            if let validationProblem {
                Text(validationProblem).foregroundStyle(.red)
            }
        }
    }

    private var timeSummary: String {
        let endText: String
        if abs(endTime.timeIntervalSinceNow) < 90 {
            endText = "Bitiş: şimdi (" + RecordFormat.time(endTime) + ")"
        } else {
            endText = "Bitiş: " + RecordFormat.time(endTime)
        }
        return endText + " · Başlangıç: " + RecordFormat.time(startTime)
    }

    private var durationText: String {
        let base = DaySummaryService.formatDuration(durationMinutes)
        return durationMinutes > 60 ? base + " · uzun" : base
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

            TextField("İçerik adı (isteğe bağlı)", text: $specificContent)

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
                Text("Dikkat: \(selectedCategory.riskLevel.rawValue)")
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
            Text("Ne izledi / ne yaptı?")
        } footer: {
            if selectedCategory == .freeYouTube {
                Text("Okul öncesi çocuklar için denetimsiz video platformları önerilmez. YouTube Kids'te “Yalnızca onaylı içerik” modunu kullanabilirsiniz.")
                    .foregroundStyle(.red)
            } else if trimmedTitle.isEmpty {
                Text("İçerik adı boş kalırsa kayıt “\(selectedCategory.shortName)” adıyla eklenir.")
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
            if !title.isEmpty, title != selectedCategory.shortName, title != QuickRecordService.defaultTitle,
               seen.insert(title.lowercased()).inserted {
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
            Text("Cihaz")
        }
    }

    // MARK: - Birlikte izleme
    private var coViewingSection: some View {
        Section {
            Toggle("Bir yetişkinle birlikte izlendi", isOn: $coViewing)
            HStack(spacing: 6) {
                Image(systemName: sessionRisk.icon)
                Text("Bu kaydın dikkat düzeyi: \(sessionRisk.rawValue)")
                    .font(.caption)
            }
            .foregroundStyle(sessionRisk.color)
        } footer: {
            Text("Ekrandakini çocukla konuşmak ve soru sormak, okul öncesi çocukların videodan öğrenmesini destekler (Strouse ve ark., 2013).")
        }
    }

    // MARK: - Ayrıntılar (B2)
    private var detailsSection: some View {
        Section {
            DisclosureGroup("Ayrıntılar (isteğe bağlı)", isExpanded: $detailsExpanded) {
                SessionContextFields(
                    place: $place,
                    duringMeal: $duringMeal,
                    reason: $reason,
                    nearBedtime: Binding(get: { nearBedtimeValue }, set: { nearBedtime = $0 }),
                    nearBedtimeIsAuto: !nearBedtimeEdited,
                    context: $selectedContext,
                    notes: $parentNotes,
                    ageMonths: selectedChild?.ageInMonths,
                    onNearBedtimeEdited: { nearBedtimeEdited = true }
                )
            }
        }
    }

    // MARK: - Kaydet
    private var saveButtonSection: some View {
        Section {
            Button {
                requestSave()
            } label: {
                HStack {
                    Spacer()
                    if isSaving {
                        ProgressView().padding(.trailing, 8)
                    }
                    Text("Kaydet")
                        .fontWeight(.semibold)
                    Spacer()
                }
            }
            .disabled(selectedChild == nil || validationProblem != nil || isSaving)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .listRowBackground(Color.clear)
        }
    }

    // MARK: - Yardımcılar

    private func applyInitialIfNeeded() {
        guard !didApplyInitial else {
            syncSelection(preferred: router.selectedChildId)
            return
        }
        didApplyInitial = true
        syncSelection(preferred: initialChildId ?? router.selectedChildId)
        if let prefill {
            if let start = prefill.start { startTime = start }
            if let end = prefill.end { endTime = end }
            if let category = prefill.category { selectedCategory = category }
            if let title = prefill.title { specificContent = title }
            if let device = prefill.device { selectedDevice = device }
            if let context = prefill.context { selectedContext = context }
            if let coViewing = prefill.coViewing { self.coViewing = coViewing }
            timesTouched = prefill.start != nil || prefill.end != nil
        } else {
            applyDefaultTimes()
            applyLastUsedChoices()
        }
    }

    /// Bitiş = şimdi, başlangıç = şimdi − son kullanılan süre (yoksa 30 dk)
    private func applyDefaultTimes() {
        let minutes = QuickRecordService.lastDuration(childId: selectedChildId, in: modelContext)
        let now = Date()
        endTime = now
        startTime = now.addingTimeInterval(-TimeInterval(minutes * 60))
    }

    private func applyLastUsedChoices() {
        guard let id = selectedChildId, let last = QuickRecordService.lastSession(childId: id, in: modelContext) else { return }
        selectedCategory = last.contentCategory
        selectedDevice = last.deviceType
    }

    private func setDuration(_ minutes: Int) {
        timesTouched = true
        showTimeEditor = false
        let now = Date()
        // Bitiş şimdi değilse (saat değiştirildiyse) bitişi koru, başlangıcı ayarla
        if endTime > now || abs(endTime.timeIntervalSince(now)) < 90 {
            endTime = now
        }
        startTime = endTime.addingTimeInterval(-TimeInterval(minutes * 60))
    }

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
        timesTouched = true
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
        timesTouched = false
        showTimeEditor = false
        applyDefaultTimes()
        specificContent = ""
        parentNotes = ""
        coViewing = false
        selectedContext = .regularRoutine
        place = nil
        duringMeal = false
        reason = nil
        nearBedtime = false
        nearBedtimeEdited = false
        appliedTemplateName = nil
    }

    private func close() {
        if let onFinished { onFinished() } else { dismiss() }
    }

    private func requestSave() {
        guard selectedChild != nil, validationProblem == nil else { return }
        if hitsMarkedDay && countsTowardLimit {
            showMarkedDayConfirm = true
        } else {
            saveSession()
        }
    }

    private func saveSession() {
        guard let child = selectedChild, validationProblem == nil else { return }
        isSaving = true

        let title = trimmedTitle.isEmpty ? selectedCategory.shortName : trimmedTitle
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
        session.place = place
        session.reason = reason
        session.duringMeal = duringMeal ? true : nil
        if nearBedtimeValue {
            session.nearBedtime = true
        } else if nearBedtimeEdited {
            session.nearBedtime = false
        }

        do {
            try QuickRecordService.insert(session, childAgeMonths: child.ageInMonths, in: modelContext)
        } catch {
            isSaving = false
            saveError = "İzleme kaydedilemedi: \(error.localizedDescription)"
            return
        }
        isSaving = false
        router.selectedChildId = child.id
        lastSaved = session
        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }

        let ask = AfterScreenPromptPolicy.shouldAsk(sessionEnd: session.endTime,
                                                    childAgeMonths: child.ageInMonths,
                                                    isEnabled: appSettings.askAfterScreen)
        if ask { AfterScreenPromptPolicy.noteAsked() }

        if isPresentedAsSheet {
            if ask {
                closeAfterPrompt = true
                promptSession = session
            } else {
                close()
            }
        } else {
            resetForm()
            toast = UndoToastData(message: title + " · " + DaySummaryService.formatDuration(session.durationMinutes) + " kaydedildi")
            if ask {
                promptSession = session
            }
        }
    }

    private func undoLast() {
        guard let session = lastSaved else { return }
        lastSaved = nil
        try? QuickRecordService.undo(session, in: modelContext)
        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
    }
}
