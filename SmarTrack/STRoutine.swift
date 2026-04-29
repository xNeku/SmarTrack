//
//  STRoutine.swift
//  SmarTrack
//

import Foundation
import SwiftData

// MARK: - Frequency

enum RoutineFrequency: String, Codable, CaseIterable {
    case daily    = "Daily"
    case weekdays = "Weekdays"
    case weekends = "Weekends"
    case weekly   = "Weekly"
    case custom   = "Custom"

    var symbol: String {
        switch self {
        case .daily:    return "repeat"
        case .weekdays: return "briefcase.fill"
        case .weekends: return "sun.max.fill"
        case .weekly:   return "calendar"
        case .custom:   return "slider.horizontal.3"
        }
    }
    var subtitle: String {
        switch self {
        case .daily:    return "Every day"
        case .weekdays: return "Mon–Fri"
        case .weekends: return "Sat & Sun"
        case .weekly:   return "Once a week"
        case .custom:   return "Custom days"
        }
    }
}

// MARK: - Scheduling Mode

enum SchedulingMode: String, Codable, CaseIterable {
    case fixed    = "Fixed"     // Exact time, notification fires at that time
    case flexible = "Flexible"  // Anytime today, no specific time constraint
    case variable = "Variable"  // Different times per day of week

    var symbol: String {
        switch self {
        case .fixed:    return "clock.fill"
        case .flexible: return "sun.and.horizon.fill"
        case .variable: return "calendar.badge.clock"
        }
    }
    var description: String {
        switch self {
        case .fixed:    return "Same time every day"
        case .flexible: return "Anytime during the day"
        case .variable: return "Different times per weekday"
        }
    }
}

// MARK: - Challenge Type

enum ChallengeType: String, Codable, CaseIterable {
    case quitSmoking   = "Quit Smoking"
    case reduceAlcohol = "Reduce Alcohol"
    case junkFood      = "Junk Food"
    case exercise      = "Exercise"
    case custom        = "Custom Habit"

    var symbol: String {
        switch self {
        case .quitSmoking:   return "smoke.fill"
        case .reduceAlcohol: return "wineglass.fill"
        case .junkFood:      return "fork.knife"
        case .exercise:      return "figure.run"
        case .custom:        return "star.fill"
        }
    }
    var unit: String {
        switch self {
        case .quitSmoking:   return "cigarettes"
        case .reduceAlcohol: return "drinks"
        case .junkFood:      return "times"
        case .exercise:      return "minutes"
        case .custom:        return "times"
        }
    }
    var askText: String {
        switch self {
        case .quitSmoking:   return "How many cigarettes today?"
        case .reduceAlcohol: return "How many drinks today?"
        case .junkFood:      return "Junk food moments today?"
        case .exercise:      return "Minutes of exercise today?"
        case .custom:        return "How many times today?"
        }
    }
}

// MARK: - Model

@Model
final class STRoutine {
    var id: UUID
    var title: String
    var notes: String
    var frequencyRaw: String
    var schedulingModeRaw: String     = SchedulingMode.flexible.rawValue
    var scheduledTime: Date?          // used in .fixed mode
    var variableTimesJSON: String     = "{}"  // JSON: {"1":"07:00",...} weekday→time
    var isActive: Bool
    var lastCompleted: Date?
    var streak: Int
    var totalCompletions: Int
    var customDays: [Int]
    var createdAt: Date
    var obsidianSource: String?
    var notificationID: String?

    // Challenge extras
    var isChallenge: Bool             = false
    var challengeTypeRaw: String?
    var challengeDailyTarget: Int     = 0    // max per day (0 = quit completely)
    var challengeStartDate: Date?

    var frequency: RoutineFrequency {
        get { RoutineFrequency(rawValue: frequencyRaw) ?? .daily }
        set { frequencyRaw = newValue.rawValue }
    }

    var schedulingMode: SchedulingMode {
        get { SchedulingMode(rawValue: schedulingModeRaw) ?? .flexible }
        set { schedulingModeRaw = newValue.rawValue }
    }

    var challengeType: ChallengeType? {
        get { challengeTypeRaw.flatMap { ChallengeType(rawValue: $0) } }
        set { challengeTypeRaw = newValue?.rawValue }
    }

    // Variable times: [weekday(1-7) : "HH:mm"]
    var variableTimes: [Int: String] {
        get {
            guard let data = variableTimesJSON.data(using: .utf8),
                  let dict = try? JSONDecoder().decode([String: String].self, from: data)
            else { return [:] }
            return Dictionary(uniqueKeysWithValues: dict.compactMap { k, v in
                guard let key = Int(k) else { return nil }
                return (key, v)
            })
        }
        set {
            let strDict = Dictionary(uniqueKeysWithValues: newValue.map { ("\($0.key)", $0.value) })
            variableTimesJSON = (try? String(data: JSONEncoder().encode(strDict), encoding: .utf8)) ?? "{}"
        }
    }

    init(
        title: String,
        notes: String = "",
        frequency: RoutineFrequency = .daily,
        schedulingMode: SchedulingMode = .flexible,
        scheduledTime: Date? = nil,
        customDays: [Int] = [],
        isChallenge: Bool = false,
        challengeType: ChallengeType? = nil,
        challengeDailyTarget: Int = 0
    ) {
        self.id                  = UUID()
        self.title               = title
        self.notes               = notes
        self.frequencyRaw        = frequency.rawValue
        self.schedulingModeRaw   = schedulingMode.rawValue
        self.scheduledTime       = scheduledTime
        self.variableTimesJSON   = "{}"
        self.isActive            = true
        self.lastCompleted       = nil
        self.streak              = 0
        self.totalCompletions    = 0
        self.customDays          = customDays
        self.createdAt           = Date()
        self.isChallenge         = isChallenge
        self.challengeTypeRaw    = challengeType?.rawValue
        self.challengeDailyTarget = challengeDailyTarget
    }

    // MARK: - Computed

    var isCompletedToday: Bool {
        guard let last = lastCompleted else { return false }
        return Calendar.current.isDateInToday(last)
    }

    var isDueToday: Bool {
        let weekday = Calendar.current.component(.weekday, from: Date())
        switch frequency {
        case .daily:    return true
        case .weekdays: return weekday >= 2 && weekday <= 6
        case .weekends: return weekday == 1 || weekday == 7
        case .weekly:
            guard let last = lastCompleted else { return true }
            return (Calendar.current.dateComponents([.day], from: last, to: Date()).day ?? 0) >= 7
        case .custom:   return customDays.contains(weekday)
        }
    }

    var scheduledTimeForToday: Date? {
        switch schedulingMode {
        case .fixed:    return scheduledTime
        case .flexible: return nil
        case .variable:
            let weekday = Calendar.current.component(.weekday, from: Date())
            guard let timeStr = variableTimes[weekday] else { return nil }
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            return f.date(from: timeStr)
        }
    }

    // MARK: - Actions

    func markCompleted() {
        let now = Date()
        if let last = lastCompleted {
            streak = Calendar.current.isDateInYesterday(last) ? streak + 1 : 1
        } else {
            streak = 1
        }
        lastCompleted    = now
        totalCompletions += 1
    }

    func resetToday() {
        guard isCompletedToday else { return }
        lastCompleted    = nil
        totalCompletions = max(0, totalCompletions - 1)
        streak           = max(0, streak - 1)
    }
}
