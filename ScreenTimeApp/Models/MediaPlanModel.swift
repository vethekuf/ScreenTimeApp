import Foundation
import SwiftData

/// Ekransız zaman aralığı (ör. akşam yemeği).
/// weekdays: Calendar.weekday değerleri (1 = Pazar ... 7 = Cumartesi); boş = her gün.
struct QuietWindow: Codable, Hashable, Identifiable {
    var id: UUID = UUID()
    var label: String = ""
    /// Günün dakikası 0...1439
    var startMinute: Int = 18 * 60
    var endMinute: Int = 19 * 60
    var weekdays: [Int] = []
    var remind: Bool = true

    init(id: UUID = UUID(), label: String = "", startMinute: Int = 18 * 60, endMinute: Int = 19 * 60,
         weekdays: [Int] = [], remind: Bool = true) {
        self.id = id
        self.label = label
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.weekdays = weekdays
        self.remind = remind
    }

    enum CodingKeys: String, CodingKey {
        case id, label, startMinute, endMinute, weekdays, remind
    }

    /// Eksik anahtarlar varsayılana düşer (ileride alan eklenirse eski JSON okunmaya devam eder).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
        startMinute = try c.decodeIfPresent(Int.self, forKey: .startMinute) ?? 18 * 60
        endMinute = try c.decodeIfPresent(Int.self, forKey: .endMinute) ?? 19 * 60
        weekdays = try c.decodeIfPresent([Int].self, forKey: .weekdays) ?? []
        remind = try c.decodeIfPresent(Bool.self, forKey: .remind) ?? true
    }
}

/// Aile Medya Planı. Ailede tek kayıt kullanılır (ilk kayıt; yoksa oluşturulur).
@Model
final class MediaPlan {
    var id: UUID = UUID()
    /// Katalogdaki plan kuralı kimlikleri (ekransız alanlar) ya da serbest metin
    var screenFreeZones: [String] = []
    /// Ailenin birlikte seçtiği kurallar: katalog kural kimlikleri ya da serbest metin
    var familyAgreements: [String] = []
    /// [QuietWindow] JSON. Şema değişmeden genişleyebilsin diye metin olarak saklanır.
    var quietWindowsJSON: String = "[]"
    var remindersEnabled: Bool = true
    var note: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init() {
        self.id = UUID()
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

extension MediaPlan {
    var quietWindows: [QuietWindow] {
        get {
            guard let data = quietWindowsJSON.data(using: .utf8),
                  let list = try? JSONDecoder().decode([QuietWindow].self, from: data) else { return [] }
            return list
        }
        set {
            if let data = try? JSONEncoder().encode(newValue),
               let text = String(data: data, encoding: .utf8) {
                quietWindowsJSON = text
            }
        }
    }
}
