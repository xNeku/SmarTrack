//
//  SettingsView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {

    @Environment(AppState.self) private var app
    @ObservedObject private var notifications = NotificationManager.shared

    @State private var notificationsEnabled: Bool = false
    @State private var showFilePicker: Bool = false
    @State private var showObsidianHelp: Bool = false

    var body: some View {
        @Bindable var bindApp = app

        Form {

            // ── Appearance ─────────────────────────────────────────
            Section("Appearance") {
                LabeledContent("Theme") {
                    Text("System Default")
                        .foregroundStyle(Color.txtSecondary)
                }
            }

            // ── Notifications ──────────────────────────────────────
            Section("Notifications") {
                HStack {
                    Label("Permission", systemImage: "bell.badge")
                    Spacer()
                    if notifications.isAuthorized {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.subheadline)
                    } else {
                        Button("Enable") {
                            Task { await notifications.requestPermission() }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }

                HStack {
                    Label("Morning Review", systemImage: "sun.max.fill")
                    Spacer()
                    Stepper("\(app.morningReviewHour):00", value: $bindApp.morningReviewHour, in: 5...11)
                        .fixedSize()
                }

                HStack {
                    Label("Evening Review", systemImage: "moon.fill")
                    Spacer()
                    Stepper("\(app.eveningReviewHour):00", value: $bindApp.eveningReviewHour, in: 17...23)
                        .fixedSize()
                }

                Button("Save Notification Schedule") {
                    notifications.cancelDayReviews()
                    notifications.scheduleDayReviews(
                        morningHour: app.morningReviewHour,
                        eveningHour: app.eveningReviewHour
                    )
                }
                .buttonStyle(.bordered)
            }

            // ── Obsidian Integration ───────────────────────────────
            Section {
                Toggle("Enable Obsidian Sync", isOn: $bindApp.obsidianEnabled)

                if app.obsidianEnabled {
                    HStack {
                        Label(
                            app.obsidianVaultPath.isEmpty ? "No vault selected" : app.obsidianVaultPath,
                            systemImage: "folder.fill"
                        )
                        .lineLimit(1)
                        .foregroundStyle(app.obsidianVaultPath.isEmpty ? .secondary : .primary)
                        Spacer()
                        Button("Choose…") { showFilePicker = true }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }

                    HStack {
                        Label("Filename", systemImage: "doc.text.fill")
                        Spacer()
                        TextField("SmarTrack.md", text: $bindApp.obsidianFileName)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 160)
                            .multilineTextAlignment(.trailing)
                    }

                    if !app.obsidianFilePath.isEmpty {
                        LabeledContent("Full Path") {
                            Text(app.obsidianFilePath)
                                .font(.caption)
                                .foregroundStyle(Color.txtSecondary)
                                .lineLimit(2)
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            NotificationCenter.default.post(name: .obsidianManualSync, object: nil)
                        } label: {
                            Label("Sincronizar ahora", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(.bordered)
                        .disabled(app.obsidianVaultPath.isEmpty)

                        Button {
                            showObsidianHelp = true
                        } label: {
                            Label("Formato", systemImage: "questionmark.circle")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.blue)
                    }
                }

            } header: {
                Text("Obsidian Integration")
            } footer: {
                Text("SmarTrack watches a markdown file in your vault and syncs tasks, routines and events automatically.")
                    .foregroundStyle(Color.txtSecondary)
                    .font(.caption)
            }

            // ── Data ───────────────────────────────────────────────
            Section("About") {
                LabeledContent("Version", value: "1.0.0 (beta)")
                LabeledContent("Built with", value: "SwiftUI · SwiftData · WidgetKit")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    // Save a security-scoped bookmark so the app can access
                    // this folder in future sessions without re-asking the user
                    app.saveObsidianBookmark(for: url)
                }
            case .failure(let error):
                print("[Settings] File picker error: \(error)")
            }
        }
        .sheet(isPresented: $showObsidianHelp) {
            ObsidianHelpView()
        }
        .task {
            await notifications.refreshStatus()
        }
    }
}

// MARK: - Obsidian Help

private struct ObsidianHelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Obsidian Sync Format")
                    .font(.title2.weight(.bold))
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.txtTertiary)
                }.buttonStyle(.plain)
            }

            Text("Create a markdown file in your vault (default: `SmarTrack.md`) with this format:")
                .foregroundStyle(Color.txtSecondary)

            ScrollView {
                Text(helpText)
                    .font(.system(.body, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Text("SmarTrack watches this file and syncs automatically whenever you save it — even from Claude chat.")
                .font(.subheadline)
                .foregroundStyle(Color.txtSecondary)

            HStack { Spacer(); Button("Got it") { dismiss() }.buttonStyle(.borderedProminent) }
        }
        .padding(24)
        .frame(width: 540, height: 480)
    }

    private var helpText: String {
"""
## Tasks
- [ ] Buy groceries @due(2026-05-01) #priority(high) #category(personal)
- [ ] Send report @due(2026-04-28) #priority(urgent) #category(work)
- [x] Morning standup #category(work)

## Events
- Team sync | 2026-04-29 10:00 | 2026-04-29 11:00 | Zoom
- Dentist   | 2026-04-30 09:00 | 2026-04-30 09:30

## Routines
- Morning run    | daily    | 07:00
- Weekly review  | weekly   | 18:00
- Gym            | custom   | 06:30 | 2,4,6
"""
    }
}
