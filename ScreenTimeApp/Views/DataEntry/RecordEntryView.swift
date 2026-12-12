import SwiftUI

/// "Kayıt Ekle" sekmesinin kabuğu: üstte "Ekran / Ekransız Etkinlik" seçimi (AppRouter.shared.recordMode).
/// Son kullanılan tür "record.lastMode" anahtarına yazılır; AppRouter açılışta bunu okur
/// (bekleyen bir bildirim / router isteği her zaman önceliklidir). Kendi NavigationStack'ini KURMAZ (ContentView sarar).
struct RecordEntryView: View {
    @ObservedObject private var router = AppRouter.shared

    init() {}

    var body: some View {
        VStack(spacing: 0) {
            Picker("Kayıt türü", selection: $router.recordMode) {
                Text("Ekran").tag(AppRouter.RecordMode.screen)
                Text("Ekransız Etkinlik").tag(AppRouter.RecordMode.screenFree)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(.systemGroupedBackground))

            Group {
                switch router.recordMode {
                case .screen:
                    ModularDataEntryView()
                case .screenFree:
                    ScreenFreeEntryView(childId: router.selectedChildId)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .onChange(of: router.recordMode) { _, newValue in
            UserDefaults.standard.set(newValue.rawValue, forKey: AppRouter.lastRecordModeKey)
        }
    }
}
