//
//  ContentView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData
import WidgetKit

struct ContentView: View {

    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx

    @Query private var tasks: [STTask]
    @Query private var routines: [STRoutine]
    @Query private var events: [STEvent]

    var body: some View {
        @Bindable var bindApp = app

        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 190, ideal: 200, max: 220)
        } detail: {
            detailView
                .background(Color.bgBase)
        }
        .sheet(isPresented: $bindApp.showAddItem) {
            AddItemView(initialType: app.addItemType)
        }
        .sheet(isPresented: $bindApp.showDayReview) {
            DayReviewView(reviewType: app.dayReviewType).environment(app)
        }
        .onAppear {
            checkDayReview()
            startObsidianWatcher()
            refreshWidget()
        }
        // Re-sync whenever the user enables Obsidian or changes the vault/file path
        .onChange(of: app.obsidianEnabled)    { startObsidianWatcher() }
        .onChange(of: app.obsidianFilePath)   { startObsidianWatcher() }
        .onReceive(NotificationCenter.default.publisher(for: .obsidianManualSync)) { _ in
            ObsidianWatcher.shared.syncNow()
        }
        .onChange(of: tasks.count)                               { refreshWidget() }
        .onChange(of: tasks.filter(\.isCompleted).count)         { refreshWidget() }
        .onChange(of: routines.count)                            { refreshWidget() }
        .onChange(of: routines.filter(\.isCompletedToday).count) { refreshWidget() }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        @Bindable var bindApp = app

        return VStack(spacing: 0) {
            // App header
            HStack(spacing: 10) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.sage)
                Text("SmarTrack")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.txtPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 14)

            Divider().background(Color.borderSubtle)

            // Nav items
            List(SidebarItem.allCases, selection: $bindApp.selectedSidebar) { item in
                NavigationLink(value: item) {
                    SidebarRow(item: item, isSelected: app.selectedSidebar == item)
                }
                .listRowBackground(SidebarRowBackground(isSelected: app.selectedSidebar == item))
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)

            Divider().background(Color.borderSubtle)

            // Bottom: quick add + review
            HStack(spacing: 8) {
                Button {
                    app.addItemType = .task
                    app.showAddItem = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.txtSecondary)
                        .frame(width: 30, height: 30)
                        .background(Color.bgCardAlt, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    app.dayReviewType = h < 17 ? .morning : .evening
                    app.showDayReview = true
                } label: {
                    Image(systemName: h < 17 ? "sun.max" : "moon.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.txtSecondary)
                        .frame(width: 30, height: 30)
                        .background(Color.bgCardAlt, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(12)
        }
        .background(Color.bgSurface)
    }

    private var h: Int { Calendar.current.component(.hour, from: Date()) }

    // MARK: - Detail

    @ViewBuilder
    private var detailView: some View {
        switch app.selectedSidebar {
        case .dashboard:  DashboardView()
        case .tasks:      TasksView()
        case .routines:   RoutinesView()
        case .challenges: ChallengesView()
        case .week:       WeekView()
        case .calendar:   CalendarView()
        case .settings:   SettingsView()
        }
    }

    // MARK: - Widget

    private func refreshWidget() {
        WidgetBridge.shared.write(tasks: tasks, routines: routines, events: events)
    }

    // MARK: - Day Review

    private func checkDayReview() {
        let key = "lastReviewDate"
        let hour = Calendar.current.component(.hour, from: Date())
        let today = Calendar.current.startOfDay(for: Date())
        let lastDay = Calendar.current.startOfDay(for: (UserDefaults.standard.object(forKey: key) as? Date) ?? .distantPast)
        guard lastDay < today, hour >= 5 else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            app.dayReviewType = hour < 17 ? .morning : .evening
            app.showDayReview = true
            UserDefaults.standard.set(Date(), forKey: key)
        }
    }

    // MARK: - Obsidian

    private func startObsidianWatcher() {
        let state = app
        guard state.obsidianEnabled, !state.obsidianVaultPath.isEmpty else { return }

        // Restore security-scoped URL from saved bookmark
        guard let vaultURL = state.startObsidianAccess() else {
            print("[Obsidian] Sin bookmark — selecciona la carpeta en Ajustes")
            return
        }

        let watcher = ObsidianWatcher.shared
        watcher.onFileChanged = { content in
            let parsed = ObsidianParser.parse(markdown: content)
            syncObsidian(parsed: parsed, source: state.obsidianFilePath)
        }
        watcher.startWatching(vaultURL: vaultURL, fileName: state.obsidianFileName)
    }

    private func syncObsidian(parsed: ObsidianParser.ParseResult, source: String) {
        for pt in parsed.tasks {
            let matchTitle = pt.title
            let desc = FetchDescriptor<STTask>(predicate: #Predicate { $0.title == matchTitle })
            let existing = (try? ctx.fetch(desc))?.first { $0.obsidianSource == source }
            if let e = existing {
                e.isCompleted = pt.isCompleted
                if pt.isCompleted && e.completedAt == nil { e.completedAt = Date() }
                e.priorityRaw = pt.priority.rawValue
                e.categoryRaw = pt.category.rawValue
                e.dueDate = pt.dueDate
            } else {
                let t = STTask(title: pt.title, dueDate: pt.dueDate, priority: pt.priority, category: pt.category, tags: pt.tags)
                t.obsidianSource = source; t.isCompleted = pt.isCompleted
                ctx.insert(t)
            }
        }
        for pe in parsed.events {
            let matchTitle = pe.title
            let desc = FetchDescriptor<STEvent>(predicate: #Predicate { $0.title == matchTitle })
            let existing = (try? ctx.fetch(desc))?.first { $0.obsidianSource == source }
            if let e = existing {
                e.startDate = pe.startDate; e.endDate = pe.endDate; e.location = pe.location
            } else {
                let ev = STEvent(title: pe.title, startDate: pe.startDate, endDate: pe.endDate, location: pe.location)
                ev.obsidianSource = source; ctx.insert(ev)
            }
        }
        for pr in parsed.routines {
            let matchTitle = pr.title
            let desc = FetchDescriptor<STRoutine>(predicate: #Predicate { $0.title == matchTitle })
            if (try? ctx.fetch(desc))?.first(where: { $0.obsidianSource == source }) == nil {
                let r = STRoutine(title: pr.title, frequency: pr.frequency, scheduledTime: pr.scheduledTime, customDays: pr.customDays)
                r.obsidianSource = source; ctx.insert(r)
            }
        }
    }
}

// MARK: - Sidebar Row Helpers (extracted to avoid type-checker timeout)

private struct SidebarRow: View {
    let item: SidebarItem
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isSelected ? Color.sage : Color.txtSecondary)
                .frame(width: 20)
            Text(item.label)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.txtPrimary : Color.txtSecondary)
        }
        .padding(.vertical, 3)
    }
}

private struct SidebarRowBackground: View {
    let isSelected: Bool

    var body: some View {
        if isSelected {
            Color.sage.opacity(0.1)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            Color.clear
        }
    }
}
