import Foundation

// ForEach(X.allCases) { ... } kullanabilmek için enum'ları Identifiable yapar.
extension ContentCategory: Identifiable { var id: String { rawValue } }
extension DeviceType: Identifiable { var id: String { rawValue } }
extension SessionContext: Identifiable { var id: String { rawValue } }
extension TemperamentType: Identifiable { var id: String { rawValue } }
extension AnalysisReport.ReportType: Identifiable { var id: String { rawValue } }
