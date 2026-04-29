//
//  DayReviewView.swift
//  SmarTrack
//
//  Shown at morning (plan your day) and evening (wrap up).
//

import SwiftUI
import SwiftData

struct DayReviewView: View {

    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var app

    @Query(filter: #Predicate<STTask> { !$0.isCompleted }) private var pendingTasks: [STTask]
    @Query private var allTasks: [STTask]
    @Query private var routines: [STRoutine]
    @Query(sort: \STEvent.startDate) private var events: [STEvent]

    let reviewType: DayReviewType

    // MARK: - Computed

    private var todayEvents: [STEvent] {
        events.filter { $0.isToday }.sorted { $0.startDate < $1.startDate }
    }

    private var todayRoutines: [STRoutine] {
        routines.filter { $0.isActive && $0.isDueToday }
    }

    private var completedToday: [STTask] {
        allTasks.filter { t in
            guard let c = t.completedAt else { return false }
            return Calendar.current.isDateInToday(c)
        }
    }

    private var pendingToday: [STTask] {
        pendingTasks.filter { $0.isDueToday || $0.dueDate == nil }
    }

    private var isMorning: Bool { reviewType == .morning }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // ── Header ─────────────────────────────────────────────
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isMorning ? "☀️ Good morning" : "🌙 Good evening")
                        .font(.title2.weight(.bold))
                    Text(Date(), format: .dateTime.weekday(.wide).day().month(.wide))
                        .font(.subheadline)
                        .foregroundStyle(Color.txtSecondary)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.txtSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .background(Color.bgCard)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    if isMorning {
                        morningContent
                    } else {
                        eveningContent
                    }

                    Spacer(minLength: 24)
                }
                .padding(24)
            }

            Divider()

            // ── Footer ─────────────────────────────────────────────
            HStack {
                Spacer()
                Button(isMorning ? "Let's go! 🚀" : "Done for today ✓") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(20)
            .background(Color.bgCard)
        }
        .frame(width: 520, height: 580)
        .background(Color.bgBase)
    }

    // MARK: - Morning

    private var morningContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Summary
            HStack(spacing: 12) {
                ReviewStatBadge(value: "\(pendingToday.count)",  label: "Tasks",    color: .sage)
                ReviewStatBadge(value: "\(todayRoutines.count)", label: "Routines", color: .sage)
                ReviewStatBadge(value: "\(todayEvents.count)",   label: "Events",   color: .mauve)
            }

            // Tasks
            if !pendingToday.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    STSectionHeader(title: "Tasks to tackle")
                    ForEach(Array(pendingToday.prefix(5))) { task in
                        HStack(spacing: 10) {
                            Image(systemName: "circle")
                                .foregroundStyle(Color.txtSecondary)
                            Text(task.title)
                                .font(.subheadline)
                            Spacer()
                            PillBadge(label: task.priority.rawValue, color: task.priority.accentColor)
                        }
                        .padding(10)
                        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            // Events
            if !todayEvents.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    STSectionHeader(title: "Schedule")
                    ForEach(todayEvents) { event in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color(hex: event.color.hex))
                                .frame(width: 3, height: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.title).font(.subheadline.weight(.medium))
                                Text(event.formattedTime).font(.caption).foregroundStyle(Color.txtSecondary)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            // Add quick task
            QuickAddTask()
        }
    }

    // MARK: - Evening

    private var eveningContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Summary
            HStack(spacing: 12) {
                ReviewStatBadge(value: "\(completedToday.count)",
                                label: "Completed",  color: .sage)
                ReviewStatBadge(value: "\(pendingToday.count)",
                                label: "Remaining",  color: pendingToday.isEmpty ? .sage : .amber)
                let routinesDone = todayRoutines.filter { $0.isCompletedToday }.count
                ReviewStatBadge(value: "\(routinesDone)/\(todayRoutines.count)",
                                label: "Routines",   color: .sage)
            }

            // Completed tasks
            if !completedToday.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    STSectionHeader(title: "Completed today 🎉")
                    ForEach(Array(completedToday.prefix(6))) { task in
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.sage)
                            Text(task.title)
                                .font(.subheadline)
                                .foregroundStyle(Color.txtSecondary)
                                .strikethrough()
                            Spacer()
                        }
                        .padding(10)
                        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            // Pending
            if !pendingToday.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    STSectionHeader(title: "Still pending")
                    ForEach(Array(pendingToday.prefix(4))) { task in
                        HStack(spacing: 10) {
                            Image(systemName: "circle").foregroundStyle(Color.txtSecondary)
                            Text(task.title).font(.subheadline)
                            Spacer()
                            PillBadge(label: task.priority.rawValue, color: task.priority.accentColor)
                        }
                        .padding(10)
                        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            if completedToday.isEmpty && pendingToday.isEmpty {
                STEmptyState(
                    symbol: "sparkles",
                    title: "Great day!",
                    subtitle: "All tasks handled. Enjoy your evening."
                )
            }
        }
    }
}

// MARK: - Sub-views

private struct ReviewStatBadge: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.txtSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct QuickAddTask: View {
    @Environment(\.modelContext) private var ctx
    @State private var title = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            STSectionHeader(title: "Quick Add")
            HStack {
                TextField("Add a task for today…", text: $title)
                    .textFieldStyle(.plain)
                    .onSubmit { save() }
                Button("Add") { save() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(title.isEmpty)
            }
            .padding(12)
            .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func save() {
        guard !title.isEmpty else { return }
        let t = STTask(title: title, dueDate: Calendar.current.startOfDay(for: Date()))
        ctx.insert(t)
        title = ""
    }
}
