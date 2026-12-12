import SwiftUI
import SwiftData

/// Kayıt ekranlarının UserDefaults anahtarlarının bakımı (tarihli sayaçlar birikmesin).
enum RecordDefaultsMaintenance {
    /// Sonu yyyyMMdd ile biten tarihli anahtar önekleri
    static let datedPrefixes = ["record.afterPromptCount.", "record.gainShown."]
    /// Tarihsiz kayıt tercihleri
    static let plainKeys = ["record.detailsExpanded", "record.lastMode"]

    /// "Tüm Verileri Temizle": tarihli ve tarihsiz tüm kayıt anahtarlarını siler.
    static func removeAll(defaults: UserDefaults = .standard) {
        for key in plainKeys { defaults.removeObject(forKey: key) }
        for key in defaults.dictionaryRepresentation().keys where datedPrefixes.contains(where: { key.hasPrefix($0) }) {
            defaults.removeObject(forKey: key)
        }
    }

    /// Uygulama açılışında: `days` günden eski (ya da tarihi okunamayan) tarihli anahtarları siler.
    static func pruneDated(olderThanDays days: Int = 7, now: Date = Date(), defaults: UserDefaults = .standard) {
        let calendar = Calendar.current
        guard let cutoff = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: now)) else { return }
        for key in defaults.dictionaryRepresentation().keys {
            guard let prefix = datedPrefixes.first(where: { key.hasPrefix($0) }) else { continue }
            let suffix = String(key.dropFirst(prefix.count))
            if let day = date(fromSuffix: suffix, calendar: calendar) {
                if day < cutoff { defaults.removeObject(forKey: key) }
            } else {
                defaults.removeObject(forKey: key)
            }
        }
    }

    /// "20260310" → tarih
    static func date(fromSuffix suffix: String, calendar: Calendar = .current) -> Date? {
        guard suffix.count == 8, let value = Int(suffix) else { return nil }
        var components = DateComponents()
        components.year = value / 10000
        components.month = (value / 100) % 100
        components.day = value % 100
        guard let month = components.month, (1...12).contains(month),
              let day = components.day, (1...31).contains(day) else { return nil }
        return calendar.date(from: components)
    }
}

/// "Ekrandan sonra ne yaptı?" sorusunun ne zaman sorulacağı.
enum AfterScreenPromptPolicy {
    static let maxPerDay = 2
    /// 13 yaş (156 ay) ve üstünde varsayılan olarak sorulmaz
    static let maxAgeMonths = 156
    /// Kaydın bitişi bu kadar saniye içinde olmalı
    static let recentWindow: TimeInterval = 2 * 60 * 60

    static func key(for day: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: day)
        let y = c.year ?? 0, m = c.month ?? 0, d = c.day ?? 0
        let mm = m < 10 ? "0" + String(m) : String(m)
        let dd = d < 10 ? "0" + String(d) : String(d)
        return "record.afterPromptCount." + String(y) + mm + dd
    }

    /// Ayar açık, yaş < 13, kaydın bitişi son 2 saatte ve bugün en fazla 2 kez sorulmuşsa true.
    static func shouldAsk(sessionEnd: Date, childAgeMonths: Int?, isEnabled: Bool,
                          now: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        guard isEnabled else { return false }
        if let m = childAgeMonths, m >= maxAgeMonths { return false }
        guard sessionEnd <= now.addingTimeInterval(5 * 60), now.timeIntervalSince(sessionEnd) <= recentWindow else { return false }
        return defaults.integer(forKey: key(for: now)) < maxPerDay
    }

    static func noteAsked(now: Date = Date(), defaults: UserDefaults = .standard) {
        let k = key(for: now)
        defaults.set(defaults.integer(forKey: k) + 1, forKey: k)
    }
}

/// Ekran kaydından hemen sonra açılan isteğe bağlı soru. Kendi NavigationStack'ini kurar;
/// çağıran `.presentationDetents([.medium, .large])` uygular.
struct AfterScreenPromptView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ScreenFreeActivity.createdAt, order: .reverse) private var pastActivities: [ScreenFreeActivity]

    private let sessionId: UUID
    private let childId: UUID
    private let sessionEnd: Date
    private let childAgeMonths: Int?
    private let onNeverAsk: () -> Void
    private let onFinished: (ScreenFreeActivity?) -> Void

    @State private var selected: RecentScreenFree?
    @State private var saveError: String?

    static let durationChoices = [15, 30, 60]

    init(session: ScreenSession, childAgeMonths: Int?,
         onNeverAsk: @escaping () -> Void,
         onFinished: @escaping (ScreenFreeActivity?) -> Void) {
        self.sessionId = session.id
        self.childId = session.childId
        self.sessionEnd = session.endTime
        self.childAgeMonths = childAgeMonths
        self.onNeverAsk = onNeverAsk
        self.onFinished = onFinished
    }

    /// Son kullanılanlar önce, sonra yaşa uyan katalog etkinlikleri (her alandan birkaç), en fazla 8
    private var choices: [RecentScreenFree] {
        var result = ScreenFreeCatalog.recent(from: pastActivities, childId: childId, limit: 4)
        var seenKeys = Set(result.map { $0.key }.filter { !$0.isEmpty })
        let categories = ScreenFreeCategory.allCases.filter { $0 != .other }
        var round = 0
        while result.count < 8 && round < 3 {
            for category in categories {
                let options = ScreenFreeCatalog.options(for: category, ageMonths: childAgeMonths)
                guard round < options.count else { continue }
                let option = options[round]
                if seenKeys.insert(option.key).inserted {
                    result.append(RecentScreenFree(key: option.key, title: option.title, icon: option.icon,
                                                   category: option.category, minutes: 0, durationUnknown: false))
                }
                if result.count >= 8 { break }
            }
            round += 1
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("İsteğe bağlı · Geçişleri görmenize yardımcı olur")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    RecordChipGrid(minimumWidth: 130) {
                        ForEach(choices) { item in
                            RecordChip(title: item.title, icon: item.icon,
                                       isSelected: selected?.id == item.id, tint: item.category.color) {
                                selected = (selected?.id == item.id) ? nil : item
                            }
                        }
                    }

                    if let selected {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Ne kadar sürdü?")
                                .font(.subheadline.weight(.semibold))
                            RecordChipGrid(minimumWidth: 80) {
                                ForEach(Self.durationChoices, id: \.self) { value in
                                    RecordChip(title: RecordFormat.chipTitle(minutes: value), isSelected: false, tint: .green) {
                                        save(selected, minutes: value, unknown: false)
                                    }
                                    .accessibilityLabel(Text("\(value) dakika"))
                                }
                                RecordChip(title: "Bilmiyorum", isSelected: false, tint: .gray) {
                                    save(selected, minutes: 0, unknown: true)
                                }
                            }
                        }
                    }

                    NavigationLink {
                        ScreenFreeEntryView(childId: childId, afterSessionId: sessionId, isPresentedAsSheet: true) {
                            onFinished(nil)
                        }
                    } label: {
                        Label("Başka bir şey…", systemImage: "square.and.pencil")
                    }

                    HStack {
                        Button("Şimdi değil") { onFinished(nil) }
                        Spacer()
                        Button("Bir daha sorma") {
                            onNeverAsk()
                            onFinished(nil)
                        }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)
                }
                .padding()
            }
            .navigationTitle("Ekrandan sonra ne yaptı?")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func save(_ item: RecentScreenFree, minutes: Int, unknown: Bool) {
        let activity = ScreenFreeActivity(
            childId: childId,
            startTime: sessionEnd,
            durationMinutes: unknown ? 0 : minutes,
            category: item.category,
            activityKey: item.key,
            title: item.title,
            durationUnknown: unknown,
            afterSessionId: sessionId
        )
        modelContext.insert(activity)
        do {
            try modelContext.save()
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
            onFinished(activity)
        } catch {
            modelContext.rollback()
            saveError = "Etkinlik kaydedilemedi: \(error.localizedDescription)"
        }
    }
}
