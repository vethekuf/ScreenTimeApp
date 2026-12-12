import SwiftUI
import UIKit

/// Katalogdan / JSON'dan gelen SF Symbol adlarını güvenle çözer:
/// simge sistemde yoksa yedeğe, o da yoksa "circle.fill"e düşer.
enum SafeSymbol {
    static let lastResort = "circle.fill"

    private static var cache: [String: String] = [:]
    private static let lock = NSLock()

    static func name(_ name: String, fallback: String? = nil) -> String {
        let key = name + "|" + (fallback ?? "")
        lock.lock()
        if let cached = cache[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        var resolved = lastResort
        if !name.isEmpty, UIImage(systemName: name) != nil {
            resolved = name
        } else if let fallback, !fallback.isEmpty, UIImage(systemName: fallback) != nil {
            resolved = fallback
        }

        lock.lock()
        cache[key] = resolved
        lock.unlock()
        return resolved
    }

    static func exists(_ name: String) -> Bool {
        UIImage(systemName: name) != nil
    }
}

/// Katalog simgelerini çizmek için: `SafeSymbolImage(activity.sembol, fallback: activity.sembolYedek)`
struct SafeSymbolImage: View {
    private let resolvedName: String

    init(_ name: String, fallback: String? = nil) {
        self.resolvedName = SafeSymbol.name(name, fallback: fallback)
    }

    var body: some View {
        Image(systemName: resolvedName)
    }
}
