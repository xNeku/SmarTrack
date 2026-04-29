//
//  DashboardView.swift
//  SmarTrack — Perezoso Edition
//

import SwiftUI
import SwiftData

struct DashboardView: View {

    @Environment(\.modelContext) private var ctx
    @Query(filter: #Predicate<STTask> { !$0.isCompleted }) private var pending: [STTask]
    @Query private var allTasks: [STTask]
    @Query private var routines: [STRoutine]
    @Query(sort: \STEvent.startDate) private var events: [STEvent]
    @Environment(AppState.self) private var app

    // MARK: - Computed

    private var todayPending: [STTask] {
        pending
            .filter { $0.isDueToday || $0.dueDate == nil }
            .sorted { priorityScore($0) > priorityScore($1) }
    }

    private var todayRoutines: [STRoutine] {
        routines.filter { $0.isActive && $0.isDueToday && !$0.isChallenge }
    }

    private var challenges: [STRoutine] {
        routines.filter { $0.isActive && $0.isChallenge }
    }

    private var todayEvents: [STEvent] {
        events.filter { $0.isToday }.sorted { $0.startDate < $1.startDate }
    }

    private var completedToday: Int {
        allTasks.filter { Calendar.current.isDateInToday($0.completedAt ?? .distantPast) }.count
    }

    private var routinesDone: Int { todayRoutines.filter { $0.isCompletedToday }.count }
    private var allDone: Bool { todayPending.isEmpty && routinesDone == todayRoutines.count && !todayRoutines.isEmpty }

    private var upcomingExams: [STTask] {
        allTasks.filter {
            $0.category == .exam && !$0.isCompleted &&
            ($0.daysUntilExam ?? Int.max) >= 0
        }
        .sorted { ($0.daysUntilExam ?? 999) < ($1.daysUntilExam ?? 999) }
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroSection
                statsRow
                if !upcomingExams.isEmpty { examBanner }
                if !todayPending.isEmpty || completedToday > 0 { taskSection }
                if !todayRoutines.isEmpty { routineSection }
                if !challenges.isEmpty { challengeSection }
                if !todayEvents.isEmpty { eventSection }
                if todayPending.isEmpty && todayRoutines.isEmpty && todayEvents.isEmpty {
                    STEmptyState(symbol: "moon.zzz.fill",
                                 title: "Nada por hoy",
                                 subtitle: "El perezoso aprueba.\nAñade algo si te aburres.")
                }
                Spacer(minLength: 40)
            }
            .padding(24)
        }
        .background(Color.bgBase)
    }

    // MARK: - Hero

    private var heroSection: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text(app.greeting.lowercased() + ".")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.txtPrimary)

                Text(Date(), format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.txtSecondary)
                    .textCase(.lowercase)

                Spacer().frame(height: 12)

                if allDone {
                    Text("todo listo. el perezoso descansa.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.sage)
                } else {
                    HStack(spacing: 6) {
                        if !todayPending.isEmpty {
                            statChip(label: "\(todayPending.count) tasks", color: .sage)
                        }
                        if !todayRoutines.isEmpty {
                            statChip(label: "\(routinesDone)/\(todayRoutines.count) routines", color: .khaki)
                        }
                        if !todayEvents.isEmpty {
                            statChip(label: "\(todayEvents.count) events", color: .steel)
                        }
                    }
                }

                Spacer().frame(height: 16)

                Button {
                    app.addItemType = .task
                    app.showAddItem = true
                } label: {
                    Label("Añadir", systemImage: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.bgBase)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.sage, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Mascot
            MascotView(allDone: allDone, size: 140)
                .padding(.trailing, 8)
        }
        .padding(20)
        .background(Color.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.borderNormal, lineWidth: 1)
        )
    }

    private func statChip(label: String, color: Color) -> some View {
        Text(label)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.12), in: Capsule())
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 10) {
            CompactStat(value: "\(todayPending.count)", label: "pendientes", symbol: "circle.dotted", color: .sage)
            CompactStat(value: "\(completedToday)", label: "completadas", symbol: "checkmark.circle.fill", color: .prioLow)
            CompactStat(value: "\(routinesDone)/\(todayRoutines.count)", label: "rutinas", symbol: "arrow.clockwise", color: .khaki)
            CompactStat(value: "\(todayEvents.count)", label: "eventos", symbol: "calendar", color: .steel)
        }
    }

    // MARK: - Exam Banner

    private var examBanner: some View {
        VStack(spacing: 0) {
            ForEach(upcomingExams.prefix(2)) { exam in
                HStack(spacing: 12) {
                    Image(systemName: "graduationcap.fill")
                        .foregroundStyle(Color.prioUrgent)
                        .font(.subheadline)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exam.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.txtPrimary)
                        if let days = exam.daysUntilExam {
                            Text(days == 0 ? "Hoy" : days == 1 ? "Mañana" : "en \(days) días")
                                .font(.caption)
                                .foregroundStyle(days <= 3 ? Color.prioUrgent : Color.txtSecondary)
                        }
                    }
                    Spacer()
                    if let d = exam.examDate {
                        Text(d, format: .dateTime.day().month())
                            .font(.caption)
                            .foregroundStyle(Color.txtTertiary)
                    }
                }
                .padding(.vertical, 10)
                if exam.id != upcomingExams.prefix(2).last?.id {
                    Divider().background(Color.borderSubtle)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(Color.prioUrgent.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.prioUrgent.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Tasks

    private var taskSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            STSectionHeader(title: "Tareas") { app.selectedSidebar = .tasks }
            VStack(spacing: 4) {
                ForEach(Array(todayPending.prefix(5))) { task in
                    DashTaskRow(task: task)
                }
                if todayPending.count > 5 {
                    Button("+ \(todayPending.count - 5) más") { app.selectedSidebar = .tasks }
                        .font(.system(size: 11))
                        .foregroundStyle(Color.txtTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                        .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Routines

    private var routineSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            STSectionHeader(title: "Rutinas") { app.selectedSidebar = .routines }
            VStack(spacing: 4) {
                ForEach(todayRoutines) { r in DashRoutineRow(routine: r) }
            }
        }
    }

    // MARK: - Challenges

    private var challengeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            STSectionHeader(title: "Retos") { app.selectedSidebar = .challenges }
            VStack(spacing: 4) {
                ForEach(challenges) { c in DashChallengeRow(challenge: c) }
            }
        }
    }

    // MARK: - Events

    private var eventSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            STSectionHeader(title: "Hoy") { app.selectedSidebar = .calendar }
            VStack(spacing: 6) {
                ForEach(todayEvents) { event in DashEventRow(event: event) }
            }
        }
    }

    private func priorityScore(_ t: STTask) -> Int {
        switch t.priority { case .urgent: return 3; case .high: return 2; case .medium: return 1; case .low: return 0 }
    }
}

// MARK: - Compact Stat

private struct CompactStat: View {
    let value: String; let label: String; let symbol: String; let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: symbol).font(.caption).foregroundStyle(color)
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Color.txtPrimary)
            Text(label).font(.system(size: 10)).foregroundStyle(Color.txtTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.borderNormal, lineWidth: 1))
    }
}

// MARK: - Task Row

private struct DashTaskRow: View {
    @Bindable var task: STTask
    var body: some View {
        HStack(spacing: 10) {
            Button { withAnimation(.spring(response: 0.3)) { task.markCompleted() } } label: {
                Circle()
                    .stroke(task.priority.accentColor.opacity(0.6), lineWidth: 1.5)
                    .frame(width: 18, height: 18)
                    .overlay(
                        Circle().fill(task.priority.accentColor.opacity(0.15))
                    )
            }
            .buttonStyle(.plain)

            Text(task.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.txtPrimary)
                .lineLimit(1)

            Spacer()

            if task.isOverdue {
                Image(systemName: "clock.badge.exclamationmark")
                    .font(.caption)
                    .foregroundStyle(Color.prioUrgent)
            }

            PillBadge(label: task.category.rawValue, color: task.category.accentColor, compact: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.borderSubtle, lineWidth: 1))
    }
}

// MARK: - Routine Row

private struct DashRoutineRow: View {
    @Bindable var routine: STRoutine
    var body: some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.3)) {
                    routine.isCompletedToday ? routine.resetToday() : routine.markCompleted()
                }
            } label: {
                Image(systemName: routine.isCompletedToday ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(routine.isCompletedToday ? Color.sage : Color.txtTertiary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)

            Text(routine.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(routine.isCompletedToday ? Color.txtSecondary : Color.txtPrimary)
                .lineLimit(1)

            Spacer()

            if let time = routine.scheduledTimeForToday {
                Text(time, style: .time)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.txtTertiary)
            }

            if routine.streak > 1 {
                HStack(spacing: 2) {
                    Image(systemName: "flame.fill").font(.caption2).foregroundStyle(.orange)
                    Text("\(routine.streak)").font(.caption2.weight(.semibold)).foregroundStyle(Color.txtSecondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.borderSubtle, lineWidth: 1))
    }
}

// MARK: - Challenge Row

private struct DashChallengeRow: View {
    @Bindable var challenge: STRoutine
    @Query private var logs: [ChallengeLog]

    private var todayLog: ChallengeLog? {
        logs.first { $0.routineID == challenge.id && $0.isToday }
    }

    var body: some View {
        HStack(spacing: 10) {
            if let type = challenge.challengeType {
                Image(systemName: type.symbol)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.amber)
                    .frame(width: 20)
            }

            Text(challenge.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.txtPrimary)
                .lineLimit(1)

            Spacer()

            if let log = todayLog {
                let target = challenge.challengeDailyTarget
                let ok = target == 0 ? log.count == 0 : log.count <= target
                Text("\(log.count) \(challenge.challengeType?.unit ?? "")")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ok ? Color.sage : Color.prioUrgent)
            } else {
                Text("sin registrar")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.txtTertiary)
            }

            if challenge.streak > 1 {
                HStack(spacing: 2) {
                    Image(systemName: "flame.fill").font(.caption2).foregroundStyle(.orange)
                    Text("\(challenge.streak)").font(.caption2.weight(.semibold)).foregroundStyle(Color.txtSecondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.amber.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.amber.opacity(0.15), lineWidth: 1))
    }
}

// MARK: - Event Row

private struct DashEventRow: View {
    let event: STEvent
    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color(hex: event.color.hex))
                .frame(width: 3)
                .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.txtPrimary)
                Text(event.formattedTime)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.txtSecondary)
            }
            Spacer()
            if event.isHappeningNow {
                PillBadge(label: "ahora", color: .sage, compact: true)
            }
        }
        .padding(12)
        .background(Color.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.borderSubtle, lineWidth: 1))
    }
}
