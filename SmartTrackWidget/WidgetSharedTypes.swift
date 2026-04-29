//
//  WidgetSharedTypes.swift
//  SmartTrackWidget Extension
//
//  Mirror of the shared types in WidgetBridge.swift (main app).
//  Keep in sync with SmarTrack/WidgetBridge.swift.
//

import Foundation

// Must match kAppGroupID in WidgetBridge.swift
let kAppGroupID = "group.com.neku.smartrack"

struct WidgetTask: Codable, Identifiable {
    let id: UUID
    let title: String
    let priority: String
    let category: String
    let isCompleted: Bool
    let isDueToday: Bool
}

struct WidgetData: Codable {
    var tasks: [WidgetTask]
    var routinesDone: Int
    var routinesTotal: Int
    var nextEventTitle: String?
    var nextEventTime: Date?
    var updatedAt: Date

    static func load(appGroupID: String = kAppGroupID) -> WidgetData {
        let defaults = UserDefaults(suiteName: appGroupID)
        guard
            let data    = defaults?.data(forKey: "widgetData"),
            let decoded = try? JSONDecoder().decode(WidgetData.self, from: data)
        else { return .placeholder }
        return decoded
    }

    static var placeholder: WidgetData {
        WidgetData(
            tasks: [
                WidgetTask(id: UUID(), title: "Design landing page", priority: "High",   category: "Work", isCompleted: false, isDueToday: true),
                WidgetTask(id: UUID(), title: "Review PR comments",  priority: "Medium", category: "Work", isCompleted: false, isDueToday: true),
                WidgetTask(id: UUID(), title: "Morning standup",     priority: "Low",    category: "Work", isCompleted: true,  isDueToday: true),
            ],
            routinesDone: 1,
            routinesTotal: 3,
            nextEventTitle: "Team sync",
            nextEventTime: Calendar.current.date(byAdding: .hour, value: 2, to: Date()),
            updatedAt: Date()
        )
    }
}
