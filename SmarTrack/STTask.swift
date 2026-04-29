//
//  STTask.swift
//  SmarTrack
//

import Foundation
import SwiftData

// MARK: - Enums

enum TaskPriority: String, Codable, CaseIterable {
    case low    = "Low"
    case medium = "Medium"
    case high   = "High"
    case urgent = "Urgent"

    var symbol: String {
        switch self {
        case .low:    return "arrow.down.circle"
        case .medium: return "minus.circle"
        case .high:   return "arrow.up.circle"
        case .urgent: return "exclamationmark.circle.fill"
        }
    }
}

enum TaskCategory: String, Codable, CaseIterable {
    case personal  = "Personal"
    case work      = "Work"
    case health    = "Health"
    case learning  = "Learning"
    case finance   = "Finance"
    case exam      = "Exam"
    case challenge = "Challenge"
    case other     = "Other"

    var symbol: String {
        switch self {
        case .personal:  return "person.fill"
        case .work:      return "briefcase.fill"
        case .health:    return "heart.fill"
        case .learning:  return "book.fill"
        case .finance:   return "dollarsign.circle.fill"
        case .exam:      return "graduationcap.fill"
        case .challenge: return "flame.fill"
        case .other:     return "tag.fill"
        }
    }
}

// MARK: - Model

@Model
final class STTask {
    var id: UUID
    var title: String
    var notes: String
    var dueDate: Date?
    var isCompleted: Bool
    var completedAt: Date?
    var priorityRaw: String
    var categoryRaw: String
    var tags: [String]
    var createdAt: Date
    var obsidianSource: String?
    var notificationID: String?

    // Exam extras
    var examSubject: String?
    var examDate: Date?

    var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    var category: TaskCategory {
        get { TaskCategory(rawValue: categoryRaw) ?? .personal }
        set { categoryRaw = newValue.rawValue }
    }

    init(
        title: String,
        notes: String = "",
        dueDate: Date? = nil,
        priority: TaskPriority = .medium,
        category: TaskCategory = .personal,
        tags: [String] = []
    ) {
        self.id          = UUID()
        self.title       = title
        self.notes       = notes
        self.dueDate     = dueDate
        self.isCompleted = false
        self.priorityRaw = priority.rawValue
        self.categoryRaw = category.rawValue
        self.tags        = tags
        self.createdAt   = Date()
    }

    var isDueToday: Bool {
        guard let due = dueDate else { return false }
        return Calendar.current.isDateInToday(due)
    }

    var isOverdue: Bool {
        guard let due = dueDate, !isCompleted else { return false }
        return due < Date()
    }

    var daysUntilExam: Int? {
        guard let d = examDate else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: d).day
    }

    func markCompleted() {
        isCompleted = true; completedAt = Date()
    }

    func markIncomplete() {
        isCompleted = false; completedAt = nil
    }
}
