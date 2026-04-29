//
//  AppState.swift
//  SmarTrack
//

import Foundation
import SwiftUI

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard  = "Dashboard"
    case tasks      = "Tasks"
    case routines   = "Routines"
    case challenges = "Retos"
    case week       = "Week"
    case calendar   = "Calendar"
    case settings   = "Settings"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .dashboard:  return "rectangle.3.group.fill"
        case .tasks:      return "checkmark.circle.fill"
        case .routines:   return "arrow.clockwise.circle.fill"
        case .challenges: return "flame.circle.fill"
        case .week:       return "clock.fill"
        case .calendar:   return "calendar.circle.fill"
        case .settings:   return "gear.circle.fill"
        }
    }

    var label: String {
        switch self {
        case .dashboard:  return "Dashboard"
        case .tasks:      return "Tareas"
        case .routines:   return "Rutinas"
        case .challenges: return "Retos"
        case .week:       return "Semana"
        case .calendar:   return "Calendario"
        case .settings:   return "Ajustes"
        }
    }
}

enum AddItemType { case task, routine, event, challenge }
enum DayReviewType { case morning, evening }

@Observable
final class AppState {
    var selectedSidebar: SidebarItem = .dashboard
    var showAddItem: Bool   = false
    var addItemType: AddItemType = .task
    var showDayReview: Bool = false
    var dayReviewType: DayReviewType = .morning

    var obsidianVaultPath: String { didSet { UserDefaults.standard.set(obsidianVaultPath, forKey: "obsidianVaultPath") } }
    var obsidianFileName: String  { didSet { UserDefaults.standard.set(obsidianFileName,  forKey: "obsidianFileName")  } }
    var obsidianEnabled: Bool     { didSet { UserDefaults.standard.set(obsidianEnabled,   forKey: "obsidianEnabled")   } }
    var morningReviewHour: Int    { didSet { UserDefaults.standard.set(morningReviewHour, forKey: "morningReviewHour") } }
    var eveningReviewHour: Int    { didSet { UserDefaults.standard.set(eveningReviewHour, forKey: "eveningReviewHour") } }

    // Security-scoped bookmark for the Obsidian vault folder
    // Persists sandbox access across app launches
    var obsidianBookmarkData: Data? {
        get { UserDefaults.standard.data(forKey: "obsidianBookmarkData") }
        set { UserDefaults.standard.set(newValue, forKey: "obsidianBookmarkData") }
    }

    init() {
        obsidianVaultPath = UserDefaults.standard.string(forKey: "obsidianVaultPath") ?? ""
        obsidianFileName  = UserDefaults.standard.string(forKey: "obsidianFileName")  ?? "SmarTrack.md"
        obsidianEnabled   = UserDefaults.standard.bool(forKey: "obsidianEnabled")
        morningReviewHour = UserDefaults.standard.object(forKey: "morningReviewHour") != nil
                            ? UserDefaults.standard.integer(forKey: "morningReviewHour") : 9
        eveningReviewHour = UserDefaults.standard.object(forKey: "eveningReviewHour") != nil
                            ? UserDefaults.standard.integer(forKey: "eveningReviewHour") : 21
    }

    var obsidianFilePath: String {
        guard !obsidianVaultPath.isEmpty else { return "" }
        return (obsidianVaultPath as NSString).appendingPathComponent(obsidianFileName)
    }

    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12:  return "buenos días"
        case 12..<18: return "buenas tardes"
        default:      return "buenas noches"
        }
    }

    // MARK: - Security-scoped bookmark

    /// Call before accessing any file inside the vault.
    /// Returns the resolved URL with active sandbox access, or nil if no bookmark saved.
    @discardableResult
    func startObsidianAccess() -> URL? {
        guard let data = obsidianBookmarkData else { return nil }
        var isStale = false
        guard let url = try? URL(
            resolvingBookmarkData: data,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) else { return nil }

        if isStale {
            // Bookmark expired — user must re-pick the folder
            obsidianBookmarkData = nil
            return nil
        }
        url.startAccessingSecurityScopedResource()
        return url
    }

    /// Save a new security-scoped bookmark for the given vault URL.
    func saveObsidianBookmark(for url: URL) {
        _ = url.startAccessingSecurityScopedResource()
        obsidianVaultPath = url.path
        obsidianBookmarkData = try? url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }
}
