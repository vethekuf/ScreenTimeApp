import SwiftUI
import UIKit

/// Ortak alt bilgi şeridi ("… kaydedildi · Geri Al"). Görünümün kendi
/// `.overlay(alignment: .bottom) { UndoToast(data: $toast) { ... } }` alanına konur.
struct UndoToastData: Equatable, Identifiable {
    let id: UUID
    let message: String
    /// nil ise yalnızca bilgi gösterilir, "Geri Al" düğmesi olmaz
    let undoTitle: String?

    init(message: String, undoTitle: String? = "Geri Al") {
        self.id = UUID()
        self.message = message
        self.undoTitle = undoTitle
    }
}

struct UndoToast: View {
    @Binding private var data: UndoToastData?
    private let onUndo: () -> Void
    private let visibleSeconds: Double = 4

    init(data: Binding<UndoToastData?>, onUndo: @escaping () -> Void) {
        self._data = data
        self.onUndo = onUndo
    }

    var body: some View {
        Group {
            if let current = data {
                HStack(spacing: 12) {
                    Text(current.message)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let undoTitle = current.undoTitle {
                        Button(undoTitle) {
                            onUndo()
                            data = nil
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .accessibilityElement(children: .contain)
                .task(id: current.id) {
                    UIAccessibility.post(notification: .announcement, argument: current.message)
                    try? await Task.sleep(nanoseconds: UInt64(visibleSeconds * 1_000_000_000))
                    if data?.id == current.id {
                        withAnimation { data = nil }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: data)
    }
}
