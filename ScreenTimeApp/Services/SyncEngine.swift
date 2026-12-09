import Foundation
import SwiftData
import SwiftUI
import Network

@MainActor
final class SyncEngine {
    
    private let modelContext: ModelContext
    private let networkMonitor = NetworkMonitor.shared
    private var isSyncing = false
    private var lastSyncDate: Date?
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    func syncIfNeeded() async {
        // Local-only mode: just mark pending items as synced
        // No actual network sync in local-only mode
        do {
            try await markPendingAsSynced()
        } catch {
            print("Local sync failed: \(error)")
        }
    }
    
    private func markPendingAsSynced() async throws {
        let sessionDescriptor = FetchDescriptor<ScreenSession>(
            predicate: #Predicate { session in
                session.syncedAt == nil
            }
        )
        
        let pendingSessions = try modelContext.fetch(sessionDescriptor)
        for session in pendingSessions {
            session.syncedAt = Date()
        }
        
        let childDescriptor = FetchDescriptor<ChildProfile>(
            predicate: #Predicate { profile in
                profile.syncedAt == nil
            }
        )
        let pendingProfiles = try modelContext.fetch(childDescriptor)
        for profile in pendingProfiles {
            profile.syncedAt = Date()
        }
        
        let courseDescriptor = FetchDescriptor<CourseSchedule>(
            predicate: #Predicate { course in
                course.syncedAt == nil
            }
        )
        let pendingCourses = try modelContext.fetch(courseDescriptor)
        for course in pendingCourses {
            course.syncedAt = Date()
        }
        
        let reportDescriptor = FetchDescriptor<AnalysisReport>(
            predicate: #Predicate { report in
                report.syncedAt == nil
            }
        )
        let pendingReports = try modelContext.fetch(reportDescriptor)
        for report in pendingReports {
            report.syncedAt = Date()
        }
        
        try modelContext.save()
    }
    
    var isOnline: Bool {
        networkMonitor.isConnected
    }
    
    var pendingChangesCount: Int {
        get async {
            let descriptor = FetchDescriptor<ScreenSession>(
                predicate: #Predicate { session in
                    session.syncedAt == nil
                }
            )
            return (try? modelContext.fetch(descriptor).count) ?? 0
        }
    }
}

// MARK: - Session DTO for Sync (kept for future Supabase integration)
struct SessionDTO: Codable {
    let id: UUID
    let familyId: UUID
    let childId: UUID
    let startTime: Date
    let endTime: Date
    let durationMinutes: Int
    let contentCategory: String
    let specificContent: String
    let deviceType: String
    let context: String
    let coViewing: Bool
    let parentNotes: String
    let createdAt: Date
    let updatedAt: Date
    let syncedAt: Date?
    
    init(from session: ScreenSession) {
        self.id = session.id
        self.familyId = UUID() // placeholder
        self.childId = session.childId
        self.startTime = session.startTime
        self.endTime = session.endTime
        self.durationMinutes = session.durationMinutes
        self.contentCategory = session.contentCategory.rawValue
        self.specificContent = session.specificContent
        self.deviceType = session.deviceType.rawValue
        self.context = session.context.rawValue
        self.coViewing = session.coViewing
        self.parentNotes = session.parentNotes
        self.createdAt = session.createdAt
        self.updatedAt = session.updatedAt
        self.syncedAt = session.syncedAt
    }
}

extension ScreenSession {
    func update(from dto: SessionDTO) {
        self.startTime = dto.startTime
        self.endTime = dto.endTime
        self.durationMinutes = dto.durationMinutes
        self.contentCategory = ContentCategory(rawValue: dto.contentCategory) ?? .other
        self.specificContent = dto.specificContent
        self.deviceType = DeviceType(rawValue: dto.deviceType) ?? .other
        self.context = SessionContext(rawValue: dto.context) ?? .other
        self.coViewing = dto.coViewing
        self.parentNotes = dto.parentNotes
        self.updatedAt = dto.updatedAt
        self.syncedAt = dto.syncedAt
    }
}

// MARK: - Network Monitor
@MainActor
final class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()
    
    @Published private(set) var isConnected = true
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    
    private init() {
        startMonitoring()
    }
    
    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isConnected = path.status == .satisfied
            }
        }
        monitor.start(queue: queue)
    }
    
    deinit {
        monitor.cancel()
    }
}