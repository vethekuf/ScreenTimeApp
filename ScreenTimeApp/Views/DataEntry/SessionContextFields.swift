import SwiftUI

/// Ekran kaydının isteğe bağlı bağlam alanları (B2): nerede, yemek sırasında mı, ne için açıldı,
/// yatışa yakın mı (otomatik önerilir), o sırada ne oluyordu, not.
/// Ekleme (ModularDataEntryView) ve düzenleme (SessionEditorView) formları ortak kullanır.
struct SessionContextFields: View {
    @Binding var place: ScreenPlace?
    @Binding var duringMeal: Bool
    @Binding var reason: ScreenReason?
    @Binding var nearBedtime: Bool
    /// Yatışa yakınlık otomatik mi belirlendi (kullanıcı değiştirmediyse true)
    let nearBedtimeIsAuto: Bool
    @Binding var context: SessionContext
    @Binding var notes: String
    let ageMonths: Int?
    /// Kullanıcı yatışa yakınlık anahtarını elle değiştirdi
    var onNearBedtimeEdited: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Nerede?")
                    .font(.subheadline.weight(.semibold))
                RecordChipGrid(minimumWidth: 120) {
                    ForEach(ScreenPlace.allCases) { item in
                        RecordChip(title: item.title, icon: item.icon, isSelected: place == item) {
                            place = (place == item) ? nil : item
                        }
                    }
                }
            }

            Toggle("Yemek sırasında", isOn: $duringMeal)

            VStack(alignment: .leading, spacing: 6) {
                Text("Ekran ne için açıldı?")
                    .font(.subheadline.weight(.semibold))
                RecordChipGrid(minimumWidth: 120) {
                    ForEach(ScreenReason.options(forAgeMonths: ageMonths)) { item in
                        RecordChip(title: item.title, icon: item.icon, isSelected: reason == item) {
                            reason = (reason == item) ? nil : item
                        }
                    }
                }
                if let note = reasonNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Toggle(isOn: Binding(get: { nearBedtime }, set: { newValue in
                nearBedtime = newValue
                onNearBedtimeEdited()
            })) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Yatış saatinden önceki 1 saatte", systemImage: "moon.fill")
                    if nearBedtimeIsAuto && nearBedtime {
                        Text("Yatış saatine göre otomatik önerildi")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Picker(selection: $context) {
                ForEach(SessionContext.allCases, id: \.self) { item in
                    Label(item.displayName, systemImage: item.icon)
                        .tag(item)
                }
            } label: {
                Text("O sırada ne oluyordu?")
            }
            .pickerStyle(.menu)

            if let guidance = Self.guidance(for: context) {
                Text(guidance)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            TextField("Not", text: $notes, axis: .vertical)
                .lineLimit(2...5)
        }
        .padding(.vertical, 4)
    }

    private var reasonNote: String? {
        guard reason == .videoCall, let m = ageMonths, m < 24 else { return nil }
        return "2 yaş altında aileyle görüntülü görüşme ekran sınırına sayılmaz ve ekransız günü bozmaz."
    }

    /// Seçilen duruma göre kısa rehber metni (suçlamayan dil)
    static func guidance(for context: SessionContext) -> String? {
        switch context {
        case .childSick:
            return "Hastalık günlerinde esneklik normaldir. Kısa bloklar, sakin içerik ve yatmadan en az 1 saat önce ekransız zaman önerilir."
        case .childTired:
            return "Yorgun çocukta hızlı tempolu içerik huzursuzluğu artırabilir. Sakin müzik, sesli hikâye veya kucakta kitap daha uygun olabilir."
        case .tantrum:
            return "Zor anlarda ekranla sakinleştirmek, çocuğun kendi duygusunu düzenlemeyi öğrenmesini zorlaştırabilir (Radesky ve ark., 2023). Önce birlikte sakinleşmeyi denemek iyi bir başlangıç olabilir."
        case .parentBusyCooking, .parentBusyCleaning, .parentBreak, .parentShower:
            return "Başlamadan sınırı söylemek geçişi kolaylaştırır: “Ben yemeği hazırlarken 20 dakika izleyebilirsin, sonra birlikte masayı kuracağız.”"
        default:
            return nil
        }
    }

    /// Kayıt, çocuğun yatış saatinden önceki 1 saat ile (veya yatıştan sonraki 2 saat ile) kesişiyor mu?
    static func isNearBedtime(start: Date, end: Date, bedtimeMinuteOfDay: Int?, calendar: Calendar = .current) -> Bool {
        guard let bedtime = bedtimeMinuteOfDay, end > start else { return false }
        let hour = (bedtime / 60) % 24
        let minute = bedtime % 60
        // Kaydın bittiği gün ve önceki günün yatış saatleri (gece yarısını geçen kayıtlar için)
        for dayOffset in [0, -1] {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: end),
                  let bed = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) else { continue }
            let windowStart = bed.addingTimeInterval(-60 * 60)
            let windowEnd = bed.addingTimeInterval(2 * 60 * 60)
            if start < windowEnd && end > windowStart { return true }
        }
        return false
    }
}
