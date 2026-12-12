import Foundation
import SwiftData

/// Tek dokunuşla ekran kaydı: son kaydı tekrarla, hazır süre, geri al.
/// Her başarılı işlemden sonra çağıran `NotificationManager.shared.dataDidChange(in:)` çağırır
/// (bu servis çağırmaz; kendisi senkron ve test edilebilir kalır).
@MainActor
enum QuickRecordService {
    static let defaultTitle = "Hızlı kayıt"

    /// Kayıt eklenirken kaldırılan "ekransız gün" işaretlerinin günleri (kayıt kimliğine göre).
    /// `undo` bunları geri getirir. Yalnızca bu oturumda bellekte tutulur.
    private static var removedMarkDays: [UUID: [Date]] = [:]

    static func lastSession(childId: UUID, in context: ModelContext) -> ScreenSession? {
        let id = childId
        var descriptor = FetchDescriptor<ScreenSession>(
            predicate: #Predicate<ScreenSession> { $0.childId == id },
            sortBy: [SortDescriptor(\ScreenSession.endTime, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    /// Son kaydın türü/cihazı/durumu/başlığı/süresi/birlikte izleme bilgisiyle, şimdi biten yeni kayıt. Kayıt yoksa nil.
    @discardableResult
    static func repeatLast(childId: UUID, endingAt: Date = Date(), in context: ModelContext) throws -> ScreenSession? {
        guard let last = lastSession(childId: childId, in: context) else { return nil }
        let minutes = min(max(1, last.durationMinutes), SessionValidation.maxMinutes)
        let session = ScreenSession(
            startTime: endingAt.addingTimeInterval(-TimeInterval(minutes * 60)),
            endTime: endingAt,
            contentCategory: last.contentCategory,
            specificContent: last.specificContent,
            deviceType: last.deviceType,
            context: last.context,
            coViewing: last.coViewing,
            childId: childId
        )
        session.placeRaw = last.placeRaw
        session.reasonRaw = last.reasonRaw
        session.duringMeal = last.duringMeal
        try insert(session, in: context)
        return session
    }

    /// Hazır süre (15/30/45/60). Son kaydın türünü kullanır; yoksa .tvCartoons / .tv / .regularRoutine, başlık "Hızlı kayıt".
    @discardableResult
    static func quickAdd(childId: UUID, minutes: Int, endingAt: Date = Date(), in context: ModelContext) throws -> ScreenSession {
        let duration = min(max(1, minutes), SessionValidation.maxMinutes)
        let last = lastSession(childId: childId, in: context)
        let session = ScreenSession(
            startTime: endingAt.addingTimeInterval(-TimeInterval(duration * 60)),
            endTime: endingAt,
            contentCategory: last?.contentCategory ?? .tvCartoons,
            specificContent: last?.specificContent ?? defaultTitle,
            deviceType: last?.deviceType ?? .tv,
            context: last?.context ?? .regularRoutine,
            coViewing: last?.coViewing ?? false,
            childId: childId
        )
        try insert(session, in: context)
        return session
    }

    /// "Geri al" için. Kayıt eklenirken kaldırılan ekransız gün işaretleri, o gün başka
    /// sınıra sayılan ekran kaydı yoksa geri getirilir.
    static func undo(_ session: ScreenSession, in context: ModelContext) throws {
        let sessionId = session.id
        let childId = session.childId
        if let rating = session.contentRating {
            context.delete(rating)
        }
        context.delete(session)
        try context.save()

        guard let days = removedMarkDays.removeValue(forKey: sessionId), !days.isEmpty else { return }
        // Yaş bilinmiyorsa en sıkı kural (tüm ekran kayıtları sayılır) uygulanır
        let age = childAgeMonths(childId: childId, in: context)
        for day in days where ScreenFreeDayService.canMark(childId: childId, day: day, childAgeMonths: age, in: context) {
            try? ScreenFreeDayService.mark(childId: childId, day: day, in: context)
        }
    }

    private static func childAgeMonths(childId: UUID, in context: ModelContext) -> Int? {
        let id = childId
        let descriptor = FetchDescriptor<ChildProfile>(predicate: #Predicate<ChildProfile> { $0.id == id })
        return (try? context.fetch(descriptor))?.first?.ageInMonths
    }

    /// Kaydı ekler; kayıt sınıra sayılıyorsa o günün "ekransız gün" işaretini kaldırır.
    static func insert(_ session: ScreenSession, childAgeMonths: Int? = nil, in context: ModelContext) throws {
        context.insert(session)
        var removedDays: [Date] = []
        if session.countsTowardScreenTime(childAgeMonths: childAgeMonths) {
            var days = [session.startTime]
            if !Calendar.current.isDate(session.startTime, inSameDayAs: session.endTime) {
                days.append(session.endTime)
            }
            for day in days {
                let marks = ScreenFreeDayService.marks(childId: session.childId, day: day, in: context)
                if !marks.isEmpty { removedDays.append(Calendar.current.startOfDay(for: day)) }
                for mark in marks { context.delete(mark) }
            }
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        if !removedDays.isEmpty {
            removedMarkDays[session.id] = removedDays
        }
    }

    /// Son kullanılan süre (dk); kayıt yoksa 30
    static func lastDuration(childId: UUID?, in context: ModelContext) -> Int {
        guard let childId, let last = lastSession(childId: childId, in: context) else { return 30 }
        return min(max(1, last.durationMinutes), 240)
    }

    /// Çocuğun en son kullandığı farklı içerik türleri (en yeni önce)
    static func recentCategories(childId: UUID?, limit: Int, in context: ModelContext) -> [ContentCategory] {
        var descriptor = FetchDescriptor<ScreenSession>(sortBy: [SortDescriptor(\ScreenSession.endTime, order: .reverse)])
        descriptor.fetchLimit = 60
        let sessions = (try? context.fetch(descriptor)) ?? []
        var result: [ContentCategory] = []
        for session in sessions where childId == nil || session.childId == childId {
            if !result.contains(session.contentCategory) {
                result.append(session.contentCategory)
            }
            if result.count >= limit { break }
        }
        return result
    }
}
