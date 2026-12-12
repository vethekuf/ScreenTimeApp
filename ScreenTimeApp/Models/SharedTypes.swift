import Foundation

/// İzleme formunu önceden doldurmak için (sayaç bitince, hızlı kayıttan ayrıntılı forma geçerken vb.)
struct SessionPrefill: Equatable {
    var start: Date?
    var end: Date?
    var category: ContentCategory?
    var title: String?
    var device: DeviceType?
    var context: SessionContext?
    var coViewing: Bool?

    init(start: Date? = nil, end: Date? = nil, category: ContentCategory? = nil, title: String? = nil,
         device: DeviceType? = nil, context: SessionContext? = nil, coViewing: Bool? = nil) {
        self.start = start
        self.end = end
        self.category = category
        self.title = title
        self.device = device
        self.context = context
        self.coViewing = coViewing
    }
}
