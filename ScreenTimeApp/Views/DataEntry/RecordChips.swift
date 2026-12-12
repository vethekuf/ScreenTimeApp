import SwiftUI

/// Kayıt formlarında kullanılan seçilebilir çip (tek veya çoklu seçim).
struct RecordChip: View {
    let title: String
    var icon: String? = nil
    let isSelected: Bool
    var tint: Color = .accentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                } else if let icon {
                    Image(systemName: icon)
                        .font(.caption)
                }
                Text(title)
                    .font(.subheadline)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 36)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? tint : Color(.secondarySystemBackground))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Çipleri satırlara yerleştiren uyarlanabilir ızgara.
struct RecordChipGrid<Content: View>: View {
    var minimumWidth: CGFloat = 96
    @ViewBuilder let content: () -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 8)], spacing: 8) {
            content()
        }
        .padding(.vertical, 4)
    }
}

/// ≥2 çocukta yatay kapsül çiplerle çocuk seçimi. Tek çocukta hiçbir şey çizmez.
struct RecordChildPicker: View {
    let children: [ChildProfile]
    @Binding var selection: UUID?

    var body: some View {
        if children.count >= 2 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(children) { child in
                        let selected = selection == child.id
                        Button {
                            selection = child.id
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: child.avatarName)
                                Text(child.name)
                                    .font(.subheadline.weight(.medium))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .foregroundStyle(selected ? Color.white : Color.primary)
                            .background(Capsule().fill(selected ? Color.accentColor : Color(.secondarySystemBackground)))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(child.name))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

/// Kayıt formlarının ortak yardımcıları
enum RecordFormat {
    /// "14:05"
    static func time(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    /// Süre çipi etiketi: 60 → "1 saat", 90 → "1,5 saat", 120 → "2 saat", 45 → "45 dk"
    static func chipTitle(minutes: Int) -> String {
        if minutes == 60 { return "1 saat" }
        if minutes == 90 { return "1,5 saat" }
        if minutes > 60 && minutes % 60 == 0 { return String(minutes / 60) + " saat" }
        return String(minutes) + " dk"
    }
}
