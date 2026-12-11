import Foundation
import SwiftData

/// Ayarlardan eklenip düzenlenebilen "Hızlı Şablon".
/// Tüm alanların varsayılan değeri olduğu için veritabanına sorunsuz eklenir.
@Model
final class QuickTemplateModel {
    var id: UUID = UUID()
    var name: String = ""
    var icon: String = "bolt.fill"
    var categoryRaw: String = ContentCategory.tvCartoons.rawValue
    var contextRaw: String = SessionContext.regularRoutine.rawValue
    var deviceRaw: String = DeviceType.tv.rawValue
    var durationMinutes: Int = 30
    /// Başlangıç saati (isteğe bağlı). nil ise "şu andan geriye" süre kadar alınır.
    var startHour: Int? = nil
    var startMinute: Int? = nil
    var coViewing: Bool = true
    var contentTitle: String = ""
    var sortOrder: Int = 0
    var createdAt: Date = Date()

    init(
        name: String,
        icon: String = "bolt.fill",
        category: ContentCategory,
        context: SessionContext,
        device: DeviceType,
        durationMinutes: Int,
        startHour: Int? = nil,
        startMinute: Int? = nil,
        coViewing: Bool = true,
        contentTitle: String = "",
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.categoryRaw = category.rawValue
        self.contextRaw = context.rawValue
        self.deviceRaw = device.rawValue
        self.durationMinutes = durationMinutes
        self.startHour = startHour
        self.startMinute = startMinute
        self.coViewing = coViewing
        self.contentTitle = contentTitle
        self.sortOrder = sortOrder
        self.createdAt = Date()
    }

    var category: ContentCategory {
        get { ContentCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var context: SessionContext {
        get { SessionContext(rawValue: contextRaw) ?? .other }
        set { contextRaw = newValue.rawValue }
    }

    var device: DeviceType {
        get { DeviceType(rawValue: deviceRaw) ?? .other }
        set { deviceRaw = newValue.rawValue }
    }

    /// Listede gösterilecek kısa özet
    var summary: String {
        var parts: [String] = []
        if let h = startHour {
            parts.append(String(format: "%02d:%02d", h, startMinute ?? 0))
        }
        parts.append("\(durationMinutes) dk")
        parts.append(category.shortName)
        parts.append(device.displayName)
        if coViewing { parts.append("birlikte") }
        return parts.joined(separator: " · ")
    }

    static let iconChoices = [
        "bolt.fill", "sunset.fill", "sunrise.fill", "moon.stars.fill", "frying.pan.fill",
        "cross.case.fill", "car.fill", "house.fill", "book.fill", "tv.fill",
        "gamecontroller.fill", "music.note", "star.fill", "heart.fill"
    ]

    /// Örnek şablonlar (her çağrıda yeni nesneler)
    static func sampleTemplates() -> [QuickTemplateModel] {
        [
            QuickTemplateModel(name: "Akşam Çizgi Filmi", icon: "sunset.fill", category: .tvCartoons, context: .regularRoutine, device: .tv, durationMinutes: 30, startHour: 17, startMinute: 45, coViewing: true, contentTitle: "Akşam çizgi filmi", sortOrder: 0),
            QuickTemplateModel(name: "Yemek Hazırlarken", icon: "frying.pan.fill", category: .controlledYouTubeKids, context: .parentBusyCooking, device: .iPad, durationMinutes: 20, coViewing: false, contentTitle: "YouTube Kids (onaylı içerik)", sortOrder: 1),
            QuickTemplateModel(name: "Sesli Hikâye", icon: "book.fill", category: .audiobooks, context: .regularRoutine, device: .iPhone, durationMinutes: 15, coViewing: false, contentTitle: "Sesli hikâye", sortOrder: 2),
            QuickTemplateModel(name: "Hafta Sonu Sabahı", icon: "sunrise.fill", category: .tvCartoons, context: .weekendMorning, device: .tv, durationMinutes: 40, startHour: 8, startMinute: 0, coViewing: true, contentTitle: "Hafta sonu çizgi filmi", sortOrder: 3),
        ]
    }

    /// İlk açılışta bir kez eklenen örnek şablonlar
    @MainActor
    static func seedDefaultsIfNeeded(in context: ModelContext) {
        let key = "quickTemplates.seeded.v1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let existing = (try? context.fetchCount(FetchDescriptor<QuickTemplateModel>())) ?? 0
        if existing == 0 {
            sampleTemplates().forEach { context.insert($0) }
            try? context.save()
        }
        UserDefaults.standard.set(true, forKey: key)
    }
}