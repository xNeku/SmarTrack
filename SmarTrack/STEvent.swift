//
//  STEvent.swift
//  SmarTrack
//

import Foundation
import SwiftData

enum EventColor: String, Codable, CaseIterable {
    case blue   = "Blue"
    case purple = "Purple"
    case green  = "Green"
    case orange = "Orange"
    case red    = "Red"
    case teal   = "Teal"
    case pink   = "Pink"
    case indigo = "Indigo"

    var hex: String {
        switch self {
        case .blue:   return "007AFF"
        case .purple: return "AF52DE"
        case .green:  return "34C759"
        case .orange: return "FF9500"
        case .red:    return "FF3B30"
        case .teal:   return "5AC8FA"
        case .pink:   return "FF2D55"
        case .indigo: return "5856D6"
        }
    }
}

@Model
final class STEvent {
    var id: UUID
    var title: String
    var notes: String
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var location: String
    var colorRaw: String
    var createdAt: Date
    var obsidianSource: String?
    var notificationID: String?

    var color: EventColor {
        get { EventColor(rawValue: colorRaw) ?? .blue }
        set { colorRaw = newValue.rawValue }
    }

    init(
        title: String,
        notes: String = "",
        startDate: Date = Date(),
        endDate: Date = Date().addingTimeInterval(3600),
        isAllDay: Bool = false,
        location: String = "",
        color: EventColor = .blue
    ) {
        self.id        = UUID()
        self.title     = title
        self.notes     = notes
        self.startDate = startDate
        self.endDate   = endDate
        self.isAllDay  = isAllDay
        self.location  = location
        self.colorRaw  = color.rawValue
        self.createdAt = Date()
    }

    // MARK: - Computed

    var isToday: Bool {
        Calendar.current.isDateInToday(startDate)
    }

    var isHappeningNow: Bool {
        let now = Date()
        return startDate <= now && endDate >= now
    }

    var duration: TimeInterval {
        endDate.timeIntervalSince(startDate)
    }

    var formattedTime: String {
        if isAllDay { return "All day" }
        let fmt = DateFormatter()
        fmt.timeStyle = .short
        return "\(fmt.string(from: startDate)) – \(fmt.string(from: endDate))"
    }
}
