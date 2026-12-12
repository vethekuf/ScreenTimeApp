import SwiftUI

/// Çalışan bir izleme sayacının satırı için veri
struct HomeTimerEntry: Identifiable, Equatable {
    let childId: UUID
    let childName: String
    let startedAt: Date
    var id: UUID { childId }

    init(childId: UUID, childName: String, startedAt: Date) {
        self.childId = childId
        self.childName = childName
        self.startedAt = startedAt
    }
}

/// Bugün ekranının en üstünde, sayaç açıkken görünen kart (çocuk başına en fazla bir sayaç).
struct HomeTimerCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let entries: [HomeTimerEntry]
    private let onStop: (UUID) -> Void
    private let onCancel: (UUID) -> Void

    init(entries: [HomeTimerEntry], onStop: @escaping (UUID) -> Void, onCancel: @escaping (UUID) -> Void) {
        self.entries = entries
        self.onStop = onStop
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("İzleme sayacı", systemImage: "timer")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.blue)

            ForEach(entries) { entry in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(entry.childName)
                            .font(.headline)
                        Spacer()
                        Text(entry.startedAt, style: .timer)
                            .font(.title2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    Text("Başlangıç: " + entry.startedAt.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    let layout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 8))
                    layout {
                        Button {
                            onStop(entry.childId)
                        } label: {
                            Label("Durdur ve Kaydet", systemImage: "stop.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        Button {
                            onCancel(entry.childId)
                        } label: {
                            Text("Vazgeç")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(entry.childName + " için sayaç çalışıyor, başlangıç " + entry.startedAt.formatted(date: .omitted, time: .shortened))
                if entry.id != entries.last?.id {
                    Divider()
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.blue.opacity(0.35), lineWidth: 1)
        )
    }
}
