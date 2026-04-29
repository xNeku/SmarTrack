//
//  SmarTrackApp.swift
//  SmarTrack
//

import SwiftUI
import SwiftData

@main
struct SmarTrackApp: App {

    @State private var appState = AppState()
    @StateObject private var notifications = NotificationManager.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([STTask.self, STRoutine.self, STEvent.self, ChallengeLog.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Migration failed (e.g. new non-optional fields added).
            // During development: wipe the store and start fresh.
            print("[SmarTrack] ModelContainer error — wiping store: \(error)")
            let storeURL = config.url
            let fm = FileManager.default
            for suffix in ["", "-shm", "-wal"] {
                let url = URL(fileURLWithPath: storeURL.path + suffix)
                try? fm.removeItem(at: url)
            }
            // Also wipe App Group container store if present
            if let groupURL = fm.containerURL(forSecurityApplicationGroupIdentifier: kAppGroupID) {
                let groupStore = groupURL
                    .appendingPathComponent("Library/Application Support/default.store")
                for suffix in ["", "-shm", "-wal"] {
                    let url = URL(fileURLWithPath: groupStore.path + suffix)
                    try? fm.removeItem(at: url)
                }
            }
            do {
                return try ModelContainer(for: schema, configurations: [config])
            } catch {
                fatalError("SmarTrack: ModelContainer failed even after wipe: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .environmentObject(notifications)
                .task {
                    await notifications.refreshStatus()
                    if notifications.isAuthorized {
                        notifications.scheduleDayReviews(
                            morningHour: appState.morningReviewHour,
                            eveningHour: appState.eveningReviewHour
                        )
                    }
                }
        }
        .modelContainer(sharedModelContainer)
        .defaultSize(width: 1100, height: 720)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))

        Settings {
            SettingsView()
                .environment(appState)
                .environmentObject(notifications)
        }
    }
}
