import Foundation
import SwiftData
import XCTest
@testable import ScreenTimeApp

/// Her test kendi bellek-içi deposunu alır. Container test boyunca bir özellikte tutulmalıdır.
@MainActor
enum TestStore {
    static func makeContainer() throws -> ModelContainer {
        let schema = Schema(AppSchema.models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

/// Test verisi yardımcıları
enum T {
    static let cal = Calendar.current

    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        var components = DateComponents()
        components.year = y
        components.month = m
        components.day = d
        components.hour = h
        components.minute = min
        return cal.date(from: components) ?? Date()
    }

    static func session(child: UUID, start: Date, minutes: Int,
                        category: ContentCategory = .tvCartoons,
                        context: SessionContext = .regularRoutine,
                        coViewing: Bool = false, title: String = "Test") -> ScreenSession {
        ScreenSession(startTime: start,
                      endTime: start.addingTimeInterval(TimeInterval(minutes * 60)),
                      contentCategory: category,
                      specificContent: title,
                      deviceType: .iPad,
                      context: context,
                      coViewing: coViewing,
                      childId: child)
    }

    static func activity(child: UUID, start: Date, minutes: Int,
                         category: ScreenFreeCategory = .movement,
                         durationUnknown: Bool = false) -> ScreenFreeActivity {
        ScreenFreeActivity(childId: child, startTime: start, durationMinutes: minutes,
                           category: category, title: "Etkinlik", durationUnknown: durationUnknown)
    }

    static func child(ageYears: Int, ageMonths: Int = 0, limit: Int = 60, now: Date = Date()) -> ChildProfile {
        let totalMonths = ageYears * 12 + ageMonths
        let birth = cal.date(byAdding: .month, value: -totalMonths, to: now) ?? now
        return ChildProfile(name: "Test", birthDate: birth, gender: "Diğer", dailyLimitMinutes: limit)
    }
}
