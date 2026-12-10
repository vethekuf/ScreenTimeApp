import SwiftUI

/// İçerik türü seçimi için iki sütunlu kart ızgarası.
struct CategoryGrid: View {
    @Binding var selection: ContentCategory

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(ContentCategory.allCases, id: \.self) { category in
                CategoryTile(category: category, isSelected: selection == category) {
                    withAnimation(.easeInOut(duration: 0.15)) { selection = category }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct CategoryTile: View {
    let category: ContentCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(category.color.opacity(isSelected ? 1 : 0.18))
                        .frame(width: 34, height: 34)
                    Image(systemName: category.icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : category.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.shortName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(category.riskLevel.color)
                            .frame(width: 6, height: 6)
                        Text(category.hint)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? category.color.opacity(0.12) : Color(.secondarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? category.color : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(category.shortName))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Cihaz seçimi için yatay çipler.
struct DeviceChips: View {
    @Binding var selection: DeviceType

    var body: some View {
        HStack(spacing: 8) {
            ForEach(DeviceType.allCases, id: \.self) { device in
                let selected = selection == device
                Button {
                    selection = device
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: device.icon)
                            .font(.title3)
                        Text(device.displayName)
                            .font(.caption2.weight(.medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(selected ? Color.white : device.color)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(selected ? device.color : device.color.opacity(0.12))
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}
