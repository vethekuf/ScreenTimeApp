import SwiftData

/// Tek şema kaynağı. Yeni bir @Model YALNIZCA buraya eklenir.
/// ScreenTimeApp.swift ve birim testleri bu listeyi kullanır.
enum AppSchema {
    static let models: [any PersistentModel.Type] = [
        // v1.1'deki 8 model (sıra korunur)
        ScreenSession.self,
        ChildProfile.self,
        CourseSchedule.self,
        AnalysisReport.self,
        DailyTip.self,
        AppSettings.self,
        ContentRatingData.self,
        QuickTemplateModel.self,
        // v1.2 yeni modeller
        ScreenFreeActivity.self,
        ScreenFreeDayMark.self,
        MediaPlan.self,
    ]

    static var schema: Schema { Schema(models) }
}
