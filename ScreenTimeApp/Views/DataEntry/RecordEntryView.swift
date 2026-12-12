import SwiftUI

/// "Kayıt Ekle" sekmesinin kabuğu.
/// İSKELET (P1 tarafından derlenebilirlik için yazıldı) — P2 bu dosyayı devralır:
/// üstte "Ekran / Ekransız etkinlik" seçimi (AppRouter.shared.recordMode) ve ekransız etkinlik formu eklenecek.
/// Kendi NavigationStack'ini KURMAZ (ContentView sarar). İmza: `init()`.
struct RecordEntryView: View {
    @ObservedObject private var router = AppRouter.shared

    init() {}

    var body: some View {
        ModularDataEntryView()
    }
}
