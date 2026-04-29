//
//  ObsidianWatcher.swift
//  SmarTrack
//
//  Watches a markdown file using a Timer + security-scoped URL.
//  Avoids kqueue (which requires O_EVTONLY and TCC access via path).
//  Instead, polls every 3 seconds using the URL the user granted access to.
//

import Foundation
import Combine

extension Notification.Name {
    static let obsidianManualSync = Notification.Name("obsidianManualSync")
}

final class ObsidianWatcher: ObservableObject {
    static let shared = ObsidianWatcher()

    @Published var lastChangedAt: Date?

    /// Called on the main thread whenever the watched file content changes.
    var onFileChanged: ((String) -> Void)?

    private var timer: Timer?
    private var vaultURL: URL?           // security-scoped folder URL
    private var fileName: String = ""
    private var lastContent: String = ""

    // MARK: - Public

    /// Start watching. vaultURL must be a security-scoped URL (from bookmark or file picker).
    func startWatching(vaultURL: URL, fileName: String) {
        stopWatching()
        self.vaultURL = vaultURL
        self.fileName = fileName

        // Read immediately
        readAndNotifyIfChanged()

        // Poll every 3 seconds
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.readAndNotifyIfChanged()
        }
        RunLoop.main.add(timer!, forMode: .common)
        print("[ObsidianWatcher] Watching: \(vaultURL.path)/\(fileName)")
    }

    func stopWatching() {
        timer?.invalidate()
        timer = nil
        vaultURL?.stopAccessingSecurityScopedResource()
        vaultURL = nil
        lastContent = ""
    }

    /// Force an immediate read (used by the "Sync now" button).
    func syncNow() {
        readAndNotifyIfChanged(force: true)
    }

    // MARK: - Private

    private func readAndNotifyIfChanged(force: Bool = false) {
        guard let vaultURL else { return }

        // Keep access alive
        _ = vaultURL.startAccessingSecurityScopedResource()

        let fileURL = vaultURL.appendingPathComponent(fileName)
        guard let content = try? String(contentsOf: fileURL, encoding: .utf8) else {
            print("[ObsidianWatcher] Cannot read: \(fileURL.path)")
            return
        }

        guard force || content != lastContent else { return }
        lastContent = content
        lastChangedAt = Date()

        DispatchQueue.main.async { [weak self] in
            self?.onFileChanged?(content)
        }
    }

    deinit { stopWatching() }
}
