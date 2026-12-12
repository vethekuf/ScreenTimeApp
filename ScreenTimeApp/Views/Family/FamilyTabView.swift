import SwiftUI

/// "Aile" sekmesi.
/// İSKELET (P1 tarafından derlenebilirlik için yazıldı) — P3 bu dosyayı devralır:
/// "Bu Hafta Neler Yaptık?", "Rozetler", "Aile Medya Planı", "İpuçları Kitaplığı" (P4), "Tüm Aile" (P4) eklenecek.
/// KENDİ NavigationStack'ini kurar; AppRouter.shared.familyDestination'ın TEK tüketicisidir. İmza: `init()`.
struct FamilyTabView: View {
    @ObservedObject private var router = AppRouter.shared
    @State private var showDeviceGuide = false

    init() {}

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showDeviceGuide = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.title2)
                                .foregroundStyle(.purple)
                                .frame(width: 40)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Cihaz Güvenlik Rehberi")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundStyle(.primary)
                                Text("Çocuğunuzun kullandığı cihazlarda ebeveyn denetimini adım adım kurun")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                } header: {
                    Text("Cihaz Güvenliği")
                }
            }
            .navigationTitle("Aile")
            .sheet(isPresented: $showDeviceGuide) {
                DeviceSetupGuideView()
            }
            .onAppear { consumeDestination() }
            .onChange(of: router.familyDestination) { _, _ in consumeDestination() }
        }
    }

    /// İskelet: yalnızca cihaz rehberini açar; diğer hedefleri P3 bağlayacak.
    private func consumeDestination() {
        guard let destination = router.familyDestination else { return }
        router.familyDestination = nil
        if destination == .deviceGuide {
            showDeviceGuide = true
        }
    }
}
