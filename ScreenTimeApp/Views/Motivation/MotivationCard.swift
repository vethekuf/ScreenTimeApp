import SwiftUI
import UIKit

/// Yeni rozet kutlaması (günde en fazla bir kez, Bugün ekranından açılır).
struct MotivationBadgeCelebrationView: View {
    private let badge: CatalogBadge
    private let onClose: () -> Void

    init(badge: CatalogBadge, onClose: @escaping () -> Void) {
        self.badge = badge
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 8)
            SafeSymbolImage(badge.sembol, fallback: badge.sembolYedek ?? "star.fill")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text("Yeni rozet")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(badge.ad)
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
            Text(badge.metin)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onClose) {
                Text("Harika")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Spacer(minLength: 8)
        }
        .padding(24)
        .accessibilityElement(children: .contain)
        .onAppear {
            UIAccessibility.post(notification: .announcement, argument: "Yeni rozet: " + badge.ad)
        }
    }
}

/// Tek bir rozet kutucuğu (kazanılmış: renkli; kazanılmamış: gri + ilerleme)
struct MotivationBadgeTile: View {
    private let badge: CatalogBadge
    private let earned: Bool
    private let progress: (current: Int, target: Int)?
    private let compact: Bool

    init(badge: CatalogBadge, earned: Bool, progress: (current: Int, target: Int)?, compact: Bool = false) {
        self.badge = badge
        self.earned = earned
        self.progress = progress
        self.compact = compact
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(earned ? Color.orange.opacity(0.18) : Color(.tertiarySystemFill))
                    .frame(width: compact ? 52 : 64, height: compact ? 52 : 64)
                SafeSymbolImage(badge.sembol, fallback: badge.sembolYedek ?? "star.fill")
                    .font(compact ? .title2 : .title)
                    .foregroundStyle(earned ? Color.orange : Color.secondary)
            }
            .overlay(alignment: .bottomTrailing) {
                if earned {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(.green)
                        .background(Circle().fill(Color(.systemBackground)))
                }
            }
            .accessibilityHidden(true)

            Text(badge.ad)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(earned ? Color.primary : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !compact {
                if earned {
                    Text("Kazanıldı")
                        .font(.caption2)
                        .foregroundStyle(.green)
                } else if let progress {
                    ProgressView(value: Double(progress.current), total: Double(max(1, progress.target)))
                        .tint(.orange)
                    Text("\(progress.current) / \(progress.target)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        var text = badge.ad + " rozeti, "
        if earned {
            text += "kazanıldı"
        } else if let progress {
            text += "kazanılmadı, \(progress.current) / \(progress.target)"
        } else {
            text += "kazanılmadı"
        }
        return text
    }
}

/// "Haftanın en güzel günü" kartı. Ekran süresi sayısı gösterilmez (deneyim §5.2).
struct MotivationBestDayCard: View {
    private let day: DaySummary
    private let highlights: [String]
    private let large: Bool

    init(day: DaySummary, highlights: [String], large: Bool = false) {
        self.day = day
        self.highlights = highlights
        self.large = large
    }

    private var dayName: String {
        day.day.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "tr_TR"))).capitalized(with: Locale(identifier: "tr_TR"))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Haftanın en güzel günü", systemImage: "star.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
            Text(dayName + " 🌟")
                .font(large ? .title.weight(.bold) : .title3.weight(.semibold))
            if !highlights.isEmpty {
                Text(highlights.joined(separator: ", "))
                    .font(large ? .title3 : .subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if day.isMarkedScreenFree {
                Text("Ekransız bir gün 🌱")
                    .font(large ? .title3 : .subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Haftanın en güzel günü: " + dayName + ". " + highlights.joined(separator: ", "))
    }
}
