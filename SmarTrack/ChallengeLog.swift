//
//  ChallengeLog.swift
//  SmarTrack
//
//  Stores the daily count for each challenge (cigarettes, drinks, etc.)
//

import Foundation
import SwiftData

@Model
final class ChallengeLog {
    var id: UUID
    var routineID: UUID        // which challenge this belongs to
    var date: Date             // start of day
    var count: Int             // how many units logged
    var notes: String

    init(routineID: UUID, count: Int, notes: String = "") {
        self.id        = UUID()
        self.routineID = routineID
        self.date      = Calendar.current.startOfDay(for: Date())
        self.count     = count
        self.notes     = notes
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
}
