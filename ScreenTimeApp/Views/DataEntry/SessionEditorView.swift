import SwiftUI
import SwiftData

/// Kayıt doğrulama kuralları (ekleme ve düzenleme ekranları ortak kullanır)
enum SessionValidation {
    /// Tek kayıt için izin verilen en uzun süre
    static let maxMinutes = 12 * 60

    /// Hata yoksa nil döner
    static func problem(start: Date, end: Date, now: Date = Date()) -> String? {
        let minutes = Int(end.timeIntervalSince(start) / 60)
        if end <= start { return "Bitiş saati başlangıçtan sonra olmalı." }
        if minutes < 1 { return "Süre en az 1 dakika olmalı." }
        if minutes > maxMinutes { return "Tek bir kayıt en fazla 12 saat olabilir. Uzun süreleri ayrı kayıtlar olarak girin." }
        if start > now.addingTimeInterval(5 * 60) { return "Henüz başlamamış bir izleme kaydedilemez. Başlangıç saatini kontrol edin." }
        if end > now.addingTimeInterval(5 * 60) { return "Bitiş saati ileride. İzleme bittikten sonra kaydedin veya bitiş saatini şimdiye çekin." }
        return nil
    }
}

/// Mevcut bir izleme kaydını düzenleme ve silme ekranı
struct SessionEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    let session: ScreenSession
    /// Silme onayında gösterilir (silinen nesneye sonradan erişmemek için önceden alınır)
    private let summary: String

    @State private var childId: UUID
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var category: ContentCategory
    @State private var title: String
    @State private var device: DeviceType
    @State private var context: SessionContext
    @State private var coViewing: Bool
    @State private var notes: String
    @State private var place: ScreenPlace?
    @State private var duringMeal: Bool
    @State private var reason: ScreenReason?
    @State private var nearBedtime: Bool
    @State private var nearBedtimeEdited = false
    @State private var showDeleteConfirm = false
    @State private var saveError: String?

    init(session: ScreenSession) {
        self.session = session
        self.summary = "\(session.specificContent) · \(session.durationMinutes) dk"
        _childId = State(initialValue: session.childId)
        _startTime = State(initialValue: session.startTime)
        _endTime = State(initialValue: session.endTime)
        _category = State(initialValue: session.contentCategory)
        _title = State(initialValue: session.specificContent)
        _device = State(initialValue: session.deviceType)
        _context = State(initialValue: session.context)
        _coViewing = State(initialValue: session.coViewing)
        _notes = State(initialValue: session.parentNotes)
        _place = State(initialValue: session.place)
        _duringMeal = State(initialValue: session.duringMeal ?? false)
        _reason = State(initialValue: session.reason)
        _nearBedtime = State(initialValue: session.nearBedtime ?? false)
    }

    private var ageMonths: Int? { children.first(where: { $0.id == childId })?.ageInMonths }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var validationProblem: String? { SessionValidation.problem(start: startTime, end: endTime) }
    private var durationMinutes: Int { max(0, Int(endTime.timeIntervalSince(startTime) / 60)) }
    private var risk: RiskLevel { RiskLevel.combined(category: category, context: context, coViewing: coViewing) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Çocuk") {
                    Picker("Çocuk", selection: $childId) {
                        ForEach(children) { child in
                            Text(child.name).tag(child.id)
                        }
                    }
                }

                Section {
                    DatePicker("Başlangıç", selection: $startTime, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    DatePicker("Bitiş", selection: $endTime, in: ...Date().addingTimeInterval(5 * 60), displayedComponents: [.date, .hourAndMinute])
                    HStack {
                        Label("Süre", systemImage: "clock.fill")
                        Spacer()
                        Text("\(durationMinutes) dk").fontWeight(.semibold)
                    }
                } header: {
                    Text("Zaman")
                } footer: {
                    if let validationProblem {
                        Text(validationProblem).foregroundStyle(.red)
                    }
                }

                Section("İçerik") {
                    CategoryGrid(selection: $category)
                    TextField("İçerik adı", text: $title)
                }

                Section("Cihaz") {
                    DeviceChips(selection: $device)
                }

                Section {
                    Toggle("Bir yetişkinle birlikte izlendi", isOn: $coViewing)
                    Label("Kaydın dikkat düzeyi: \(risk.rawValue)", systemImage: risk.icon)
                        .font(.caption)
                        .foregroundStyle(risk.color)
                } header: {
                    Text("Birlikte izleme")
                }

                Section {
                    SessionContextFields(
                        place: $place,
                        duringMeal: $duringMeal,
                        reason: $reason,
                        nearBedtime: $nearBedtime,
                        nearBedtimeIsAuto: false,
                        context: $context,
                        notes: $notes,
                        ageMonths: ageMonths,
                        onNearBedtimeEdited: { nearBedtimeEdited = true }
                    )
                } header: {
                    Text("Ayrıntılar")
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Kaydı Sil", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Kaydı Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .disabled(validationProblem != nil)
                }
            }
            .confirmationDialog("Bu kayıt silinsin mi?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Kaydı Sil", role: .destructive) { deleteSession() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("\(summary). Bu işlem geri alınamaz.")
            }
            .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func save() {
        session.childId = childId
        session.startTime = startTime
        session.endTime = endTime
        session.recalculateDuration()
        session.contentCategory = category
        session.specificContent = trimmedTitle.isEmpty ? category.shortName : trimmedTitle
        session.deviceType = device
        session.context = context
        session.coViewing = coViewing
        session.parentNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        session.place = place
        session.reason = reason
        session.duringMeal = duringMeal ? true : (session.duringMeal == nil ? nil : false)
        if nearBedtimeEdited || session.nearBedtime != nil {
            session.nearBedtime = nearBedtime
        }
        session.updatedAt = Date()
        do {
            try modelContext.save()
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
            dismiss()
        } catch {
            saveError = "Değişiklikler kaydedilemedi: \(error.localizedDescription)"
        }
    }

    private func deleteSession() {
        if let rating = session.contentRating {
            modelContext.delete(rating)
        }
        modelContext.delete(session)
        do {
            try modelContext.save()
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
            dismiss()
        } catch {
            saveError = "Kayıt silinemedi: \(error.localizedDescription)"
        }
    }
}
