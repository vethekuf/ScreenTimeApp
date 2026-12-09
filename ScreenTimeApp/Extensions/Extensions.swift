import Foundation
import SwiftUI
import SwiftData

// MARK: - Date Extensions
extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
    
    var endOfDay: Date {
        Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!.addingTimeInterval(-1)
    }
    
    func isSameDay(as otherDate: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: otherDate)
    }
    
    var hour: Int {
        Calendar.current.component(.hour, from: self)
    }
    
    var minute: Int {
        Calendar.current.component(.minute, from: self)
    }
    
    var weekday: Int {
        Calendar.current.component(.weekday, from: self)
    }
    
    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
    
    func adding(minutes: Int) -> Date {
        self.addingTimeInterval(TimeInterval(minutes * 60))
    }
}

// MARK: - Color Extensions
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .srgb,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    func lighter(by percentage: CGFloat = 0.2) -> Color {
        self.opacity(1 - percentage)
    }
    
    func darker(by percentage: CGFloat = 0.2) -> Color {
        self.opacity(1 + percentage)
    }
}

// MARK: - String Extensions
extension String {
    var localized: String {
        NSLocalizedString(self, comment: "")
    }
    
    func truncate(to length: Int, trailing: String = "...") -> String {
        if self.count > length {
            return String(self.prefix(length)) + trailing
        }
        return self
    }
    
    var isValidEmail: Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: self)
    }
}

// MARK: - Array Extensions
extension Array where Element: Hashable {
    func unique() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

extension Array where Element == ScreenSession {
    var totalMinutes: Int {
        reduce(0) { $0 + $1.durationMinutes }
    }
    
    var coViewingCount: Int {
        filter(\.coViewing).count
    }
    
    var averageDuration: Int {
        guard !isEmpty else { return 0 }
        return totalMinutes / count
    }
    
    func groupedByCategory() -> [ContentCategory: [ScreenSession]] {
        Dictionary(grouping: self, by: \.contentCategory)
    }
    
    func groupedByDevice() -> [DeviceType: [ScreenSession]] {
        Dictionary(grouping: self, by: \.deviceType)
    }
    
    func groupedByContext() -> [SessionContext: [ScreenSession]] {
        Dictionary(grouping: self, by: \.context)
    }
    
    func groupedByDay() -> [Date: [ScreenSession]] {
        Dictionary(grouping: self) { session in
            session.startTime.startOfDay
        }
    }
    
    func groupedByWeek() -> [Date: [ScreenSession]] {
        Dictionary(grouping: self) { session in
            Calendar.current.dateInterval(of: .weekOfYear, for: session.startTime)?.start ?? session.startTime.startOfDay
        }
    }
}

// MARK: - View Extensions
extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    func cardStyle(padding: CGFloat = 16, cornerRadius: CGFloat = 12, shadow: Bool = true) -> some View {
        self
            .padding(16)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content
    ) -> some View {
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
    
    func onTapGesture(count: Int = 1, perform action: @escaping () -> Void) -> some View {
        self.onTapGesture(count: count, perform: action)
    }
}

// MARK: - Color Extensions for Categories
extension ContentCategory {
    var color: Color {
        Color(hex: colorHex)
    }
}

// MARK: - DeviceType Extensions
extension DeviceType {
    var color: Color {
        switch self {
        case .iPhone: return .blue
        case .iPad: return .purple
        case .tv: return .green
        case .other: return .gray
        }
    }
}

// MARK: - RiskLevel Extensions
extension RiskLevel {
    var color: Color {
        switch self {
        case .low: return .green
        case .medium: return .orange
        case .high: return .red
        case .unknown: return .gray
        }
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let sessionAdded = Notification.Name("sessionAdded")
    static let sessionUpdated = Notification.Name("sessionUpdated")
    static let sessionDeleted = Notification.Name("sessionDeleted")
    static let childAdded = Notification.Name("childAdded")
    static let childUpdated = Notification.Name("childUpdated")
    static let reportGenerated = Notification.Name("reportGenerated")
    static let settingsChanged = Notification.Name("settingsChanged")
    static let dailyTipShown = Notification.Name("dailyTipShown")
}

// MARK: - UserDefaults Keys
struct UserDefaultsKeys {
    static let notificationsEnabled = "notificationsEnabled"
    static let dailyReportTime = "dailyReportTime"
    static let weeklyReportDay = "weeklyReportDay"
    static let autoAnalysisEnabled = "autoAnalysisEnabled"
    static let coViewingReminders = "coViewingReminders"
    static let bedtimeWarnings = "bedtimeWarnings"
    static let instrumentalUseWarnings = "instrumentalUseWarnings"
    static let siblingConflictAlerts = "siblingConflictAlerts"
    static let colorScheme = "colorScheme"
    static let language = "language"
    static let dataRetentionDays = "dataRetentionDays"
    static let onboardingCompleted = "onboardingCompleted"
    static let lastDailyTipDate = "lastDailyTipDate"
    static let lastWeeklyReportDate = "lastWeeklyReportDate"
}

// MARK: - Constants
struct AppConstants {
    static let maxDailyTips = 500
    static let defaultDailyLimit4Years = 25
    static let defaultDailyLimit5Years = 30
    static let defaultBedtimeHour = 20
    static let defaultBedtimeMinute = 30
    static let defaultWakeHour = 7
    static let defaultWakeMinute = 0
    static let screenTimeBeforeBedLimitMinutes = 90
    static let maxSessionDuration4Years = 25
    static let maxSessionDuration5Years = 30
    static let attentionSpan4Years = 10
    static let attentionSpan5Years = 15
    static let coViewingBonusMinutes = 10
    static let maxContentSuggestions = 10
    static let maxRecentTemplates = 4
    static let maxContentBreakdownItems = 10
    static let maxWarningsPerReport = 10
    static let maxRecommendationsPerReport = 10
    static let maxInsightsPerReport = 10
    static let cacheExpirationHours = 24
    static let maxCacheSize = 200
    static let dailyTipPriorityRange = 1...500
    static let minimumSessionDuration = 5
    static let maximumSessionDuration = 180
    static let quickTimeOptions = [10, 15, 20, 30, 45, 60]
    static let dnsCleanBrowsing1 = "185.228.168.168"
    static let dnsCleanBrowsing2 = "185.228.169.169"
    static let cleanBrowsingVerificationURL = "https://dnsleaktest.com"
    static let samsungKidsPINResetEmail = "kidshome.pin@samsung.com"
    static let youtubeKidsApprovedContentMode = "Onaylanan İçerik"
    static let youtubeKidsSearchEnabled = false
    static let youtubeKidsAutoPlayEnabled = false
    static let youtubeKidsTimerMinutes = 35
    static let samsungTVMaxVolume = 70
    static let samsungTVContentRating = "4-5 yaş"
    static let iPhoneScreenTimeDailyLimit = 20
    static let familySharingOrganizerRole = "Organizer"
    static let iPhoneSleepFocusStart = "20:00"
    static let iPhoneSleepFocusEnd = "07:00"
    static let iPhoneAllowedDuringSleep = ["Phone", "Messages"]
    static let appGroupIdentifier = "group.com.screentime.analiz"
    static let backgroundRefreshInterval: TimeInterval = 3600 // 1 hour
    static let dataRetentionDefaultDays = 365
    static let maxDataRetentionDays = 730
    static let minimumDataRetentionDays = 30
}

// MARK: - Development Helpers
#if DEBUG
extension ScreenSession {
    static var preview: ScreenSession {
        ScreenSession(
            startTime: Date().addingTimeInterval(-30 * 60),
            endTime: Date(),
            contentCategory: .tvCartoons,
            specificContent: "Niloya - Bölüm 15",
            deviceType: .iPhone,
            context: .regularRoutine,
            coViewing: true,
            parentNotes: "Akşam rutini",
            childId: UUID()
        )
    }
}

extension ChildProfile {
    static var preview: ChildProfile {
        ChildProfile(
            name: "Elif",
            birthDate: Calendar.current.date(byAdding: .year, value: -4, to: Date())!,
            gender: "Kız",
            dailyLimitMinutes: 25,
            temperament: .balanced
        )
    }
    
    static var previewBoy: ChildProfile {
        ChildProfile(
            name: "Ali",
            birthDate: Calendar.current.date(byAdding: .year, value: -5, to: Date())!,
            gender: "Erkek",
            dailyLimitMinutes: 30,
            temperament: .highEnergy
        )
    }
}

extension ScreenSession {
    static var previewSessions: [ScreenSession] {
        let calendar = Calendar.current
        let now = Date()
        let childId = UUID()
        
        return [
            ScreenSession(
                startTime: calendar.date(byAdding: .hour, value: -2, to: now)!,
                endTime: calendar.date(byAdding: .hour, value: -1, to: now)!,
                contentCategory: .tvCartoons,
                specificContent: "Niloya - Bölüm 15",
                deviceType: .tablet,
                context: .regularRoutine,
                coViewing: true,
                parentNotes: "Akşam rutini",
                childId: childId
            ),
            ScreenSession(
                startTime: calendar.date(byAdding: .day, value: -1, to: now)!,
                endTime: calendar.date(byAdding: .day, value: -1, to: now)!.addingTimeInterval(20 * 60),
                contentCategory: .educationalApps,
                specificContent: "MentalUP - Dikkat Oyunu",
                deviceType: .tablet,
                context: .regularRoutine,
                coViewing: false,
                parentNotes: "",
                childId: childId
            ),
            ScreenSession(
                startTime: calendar.date(byAdding: .day, value: -2, to: now)!,
                endTime: calendar.date(byAdding: .day, value: -2, to: now)!.addingTimeInterval(15 * 60),
                contentCategory: .scienceVideos,
                specificContent: "Ege ile Gaga - Su Deneyleri",
                deviceType: .tv,
                context: .regularRoutine,
                coViewing: true,
                parentNotes: "Birlikte izledik",
                childId: childId
            )
        ]
    }
}
#endif