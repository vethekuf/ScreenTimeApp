import Foundation

/// Ekranın kullanıldığı yer. rawValue ScreenSession.placeRaw'a yazılır: SABİT.
enum ScreenPlace: String, CaseIterable, Codable, Identifiable {
    case home = "home"
    case school = "school"
    case car = "car"
    case restaurant = "restaurant"
    case visit = "visit"
    case waitingRoom = "waitingRoom"
    case outdoors = "outdoors"
    case other = "other"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Ev"
        case .school: return "Okul / kreş"
        case .car: return "Araba / yolculuk"
        case .restaurant: return "Restoran / kafe"
        case .visit: return "Misafirlik"
        case .waitingRoom: return "Bekleme salonu"
        case .outdoors: return "Dışarıda / park"
        case .other: return "Diğer"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .school: return "building.columns.fill"
        case .car: return "car.fill"
        case .restaurant: return "fork.knife"
        case .visit: return "person.2.fill"
        case .waitingRoom: return "clock.fill"
        case .outdoors: return "tree.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

/// Ekranın açılma amacı. rawValue ScreenSession.reasonRaw'a yazılır: SABİT.
enum ScreenReason: String, CaseIterable, Codable, Identifiable {
    case calming = "calming"
    case occupying = "occupying"
    case learning = "learning"
    case reward = "reward"
    case familyTime = "familyTime"
    case ownChoice = "ownChoice"
    case homework = "homework"
    case videoCall = "videoCall"
    case socialContact = "socialContact"
    case other = "other"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .calming: return "Sakinleştirme"
        case .occupying: return "Oyalama / meşgul etme"
        case .learning: return "Öğrenme"
        case .reward: return "Ödül"
        case .familyTime: return "Aile vakti"
        case .ownChoice: return "Kendi isteğiyle"
        case .homework: return "Ödev / okul"
        case .videoCall: return "Görüntülü görüşme"
        case .socialContact: return "Arkadaşlarla iletişim"
        case .other: return "Diğer"
        }
    }

    var icon: String {
        switch self {
        case .calming: return "wind"
        case .occupying: return "hourglass"
        case .learning: return "graduationcap.fill"
        case .reward: return "star.fill"
        case .familyTime: return "person.3.fill"
        case .ownChoice: return "hand.point.up.left.fill"
        case .homework: return "pencil"
        case .videoCall: return "video.fill"
        case .socialContact: return "bubble.left.and.bubble.right.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    /// Yaşa göre gösterilecek seçenekler. Yaş bilinmiyorsa tam liste.
    static func options(forAgeMonths months: Int?) -> [ScreenReason] {
        guard let m = months else { return allCases }
        if m < 24 { return [.calming, .occupying, .videoCall, .other] }
        if m < 72 { return [.calming, .occupying, .learning, .reward, .familyTime, .ownChoice, .videoCall, .other] }
        if m < 156 { return [.calming, .occupying, .learning, .reward, .familyTime, .ownChoice, .homework, .videoCall, .other] }
        return allCases
    }
}

extension ScreenSession {
    var place: ScreenPlace? {
        get {
            guard let raw = placeRaw else { return nil }
            return ScreenPlace(rawValue: raw)
        }
        set { placeRaw = newValue?.rawValue }
    }

    var reason: ScreenReason? {
        get {
            guard let raw = reasonRaw else { return nil }
            return ScreenReason(rawValue: raw)
        }
        set { reasonRaw = newValue?.rawValue }
    }

    /// 24 ay altında görüntülü görüşme ekran sınırına sayılmaz ve ekransız günü bozmaz (AAP 2016 muafiyeti).
    func countsTowardScreenTime(childAgeMonths: Int?) -> Bool {
        if let m = childAgeMonths, m < 24, reason == .videoCall { return false }
        return true
    }
}
