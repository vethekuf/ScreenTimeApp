import Foundation
import SwiftData

/// "Ekransız gün" işaretleri. Gün başına çocuk başına en fazla bir kayıt tutulur.
@MainActor
enum ScreenFreeDayService {
    static func marks(childId: UUID, day: Date, in context: ModelContext) -> [ScreenFreeDayMark] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let id = childId
        let descriptor = FetchDescriptor<ScreenFreeDayMark>(
            predicate: #Predicate<ScreenFreeDayMark> { $0.childId == id && $0.day >= start && $0.day < end }
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    static func isMarked(childId: UUID, day: Date, in context: ModelContext) -> Bool {
        !marks(childId: childId, day: day, in: context).isEmpty
    }

    /// O gün sınıra sayılan bir ekran kaydı varsa gün ekransız olarak işaretlenemez.
    /// (24 ay altında görüntülü görüşme sayılmaz.)
    static func canMark(childId: UUID, day: Date, childAgeMonths: Int?, in context: ModelContext) -> Bool {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let id = childId
        let descriptor = FetchDescriptor<ScreenSession>(
            predicate: #Predicate<ScreenSession> { $0.childId == id && $0.startTime < end && $0.endTime > start }
        )
        let sessions = (try? context.fetch(descriptor)) ?? []
        return !sessions.contains { $0.countsTowardScreenTime(childAgeMonths: childAgeMonths) }
    }

    /// Zaten işaretliyse var olanı döner (çift kayıt olmaz). Kaydeder.
    @discardableResult
    static func mark(childId: UUID, day: Date = Date(), in context: ModelContext) throws -> ScreenFreeDayMark {
        if let existing = marks(childId: childId, day: day, in: context).first {
            return existing
        }
        let mark = ScreenFreeDayMark(childId: childId, day: day)
        context.insert(mark)
        try context.save()
        return mark
    }

    /// İşareti kaldırır ("Geri Al"). Kaydeder.
    static func unmark(childId: UUID, day: Date, in context: ModelContext) throws {
        let list = marks(childId: childId, day: day, in: context)
        guard !list.isEmpty else { return }
        for mark in list { context.delete(mark) }
        try context.save()
    }
}
