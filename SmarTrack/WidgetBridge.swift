//
//  WidgetBridge.swift
//  SmarTrack
//
//  Shared data contract between the main app and the widget extension.
//  The main app WRITES here; the widget READS from here.
//  Both targets must have the same App Group ID in their entitlements.
//

import Foundation
import SwiftUI
import WidgetKit

// MARK: - App Group ID
// ⚠️  Change this to match what you set in Xcode → Signing & Capabilities → App Groups
let kAppGroupID = "group.com.neku.smartrack"

// MARK: - Shared model (Codable, used by both targets)

struct WidgetTask: Codable, Identifiable {
    let id: UUID
    let title: String
    let priority: String   // "Low" | "Medium" | "High" | "Urgent"
    let category: String   // e.g. "Work"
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
}

// MARK: - Writer (main app side)

@MainActor
final class WidgetBridge {
    static let shared = WidgetBridge()
    private let key = "widgetData"

    func write(tasks: [STTask], routines: [STRoutine], events: [STEvent]) {
        let widgetTasks = tasks.map { t in
            WidgetTask(
                id: t.id,
                title: t.title,
                priority: t.priorityRaw,
                category: t.categoryRaw,
                isCompleted: t.isCompleted,
                isDueToday: t.isDueToday
            )
        }

        let todayRoutines = routines.filter { $0.isActive && $0.isDueToday }
        let done          = todayRoutines.filter { $0.isCompletedToday }.count

        let nextEvent = events
            .filter { $0.startDate > Date() }
            .sorted { $0.startDate < $1.startDate }
            .first

        let data = WidgetData(
            tasks: widgetTasks,
            routinesDone: done,
            routinesTotal: todayRoutines.count,
            nextEventTitle: nextEvent?.title,
            nextEventTime: nextEvent?.startDate,
            updatedAt: Date()
        )

        if let encoded = try? JSONEncoder().encode(data) {
            let defaults = UserDefaults(suiteName: kAppGroupID)
            defaults?.set(encoded, forKey: key)
            defaults?.synchronize()
        }

        // Tell WidgetKit to refresh — wrapped in canImport so it compiles
        // even if WidgetKit isn't linked to this target.
        reloadWidget()
    }

    private func reloadWidget() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// MARK: - Reader helper (also used by widget extension)

extension WidgetData {
    static func load(appGroupID: String = kAppGroupID) -> WidgetData {
        let defaults = UserDefaults(suiteName: appGroupID)
        guard
            let data = defaults?.data(forKey: "widgetData"),
            let decoded = try? JSONDecoder().decode(WidgetData.self, from: data)
        else {
            return WidgetData.placeholder
        }
        return decoded
    }

    static var placeholder: WidgetData {
        WidgetData(
            tasks: [
                WidgetTask(id: UUID(), title: "Design landing page",  priority: "High",   category: "Work",     isCompleted: false, isDueToday: true),
                WidgetTask(id: UUID(), title: "Review PR comments",   priority: "Medium", category: "Work",     isCompleted: false, isDueToday: true),
                WidgetTask(id: UUID(), title: "Morning standup",      priority: "Low",    category: "Work",     isCompleted: true,  isDueToday: true),
            ],
            routinesDone: 1,
            routinesTotal: 3,
            nextEventTitle: "Team sync",
            nextEventTime: Calendar.current.date(byAdding: .hour, value: 2, to: Date()),
            updatedAt: Date()
        )
    }
}
