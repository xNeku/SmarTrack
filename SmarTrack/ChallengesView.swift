//
//  ChallengesView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData

struct ChallengesView: View {

    @Environment(\.modelContext) private var ctx
    @Query(filter: #Predicate<STRoutine> { $0.isChallenge }) private var challenges: [STRoutine]
    @Query private var logs: [ChallengeLog]
    @Environment(AppState.self) private var app

    @State private var showLog: STRoutine? = nil
    @State private var logCount: String = ""
    @State private var logNotes: String = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if challenges.isEmpty {
                    emptyState
                } else {
                    ForEach(challenges) { challenge in
                        ChallengeCard(challenge: challenge, logs: logs) {
                            showLog = challenge
                            logCount = ""
                            logNotes = ""
                        }
                    }
                }
                Spacer(minLength: 40)
            }
            .padding(24)
        }
        .background(Color.bgBase)
        .toolbar {
            ToolbarItem {
                Button {
                    app.addItemType = .challenge
                    app.showAddItem = true
                } label: {
                    Label("Nuevo reto", systemImage: "plus")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.amber)
                .controlSize(.small)
            }
        }
        .navigationTitle("Retos")
        .sheet(item: $showLog) { challenge in
            LogChallengeSheet(challenge: challenge, count: $logCount, notes: $logNotes) {
                saveLog(for: challenge)
                showLog = nil
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            MascotView(allDone: true, size: 120)
            STEmptyState(
                symbol: "flame.fill",
                title: "Sin retos activos",
                subtitle: "Añade un reto para rastrear hábitos:\ndejar de fumar, reducir alcohol, etc."
            )
        }
        .padding(.top, 40)
    }

    private func saveLog(for challenge: STRoutine) {
        guard let count = Int(logCount) else { return }
        // Remove existing today log if any
        if let existing = logs.first(where: { $0.routineID == challenge.id && $0.isToday }) {
            ctx.delete(existing)
        }
        let log = ChallengeLog(routineID: challenge.id, count: count, notes: logNotes)
        ctx.insert(log)

        // Update streak: if count <= target, it's a win
        let isWin = challenge.challengeDailyTarget == 0 ? count == 0 : count <= challenge.challengeDailyTarget
        if isWin { challenge.markCompleted() }
    }
}

// MARK: - Challenge Card

private struct ChallengeCard: View {
    @Bindable var challenge: STRoutine
    let logs: [ChallengeLog]
    let onLog: () -> Void

    private var todayLog: ChallengeLog? {
        logs.first { $0.routineID == challenge.id && $0.isToday }
    }

    private var recentLogs: [ChallengeLog] {
        logs.filter { $0.routineID == challenge.id }
            .sorted { $0.date > $1.date }
            .prefix(7)
            .reversed()
    }

    private var isWinToday: Bool {
        guard let log = todayLog else { return false }
        return challenge.challengeDailyTarget == 0 ? log.count == 0 : log.count <= challenge.challengeDailyTarget
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.amber.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: challenge.challengeType?.symbol ?? "star.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.amber)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(challenge.title)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.txtPrimary)
                    if let type = challenge.challengeType {
                        let target = challenge.challengeDailyTarget
                        Text(target == 0 ? "Meta: cero \(type.unit)" : "Meta: máx \(target) \(type.unit)/día")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.txtTertiary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    if challenge.streak > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "flame.fill").foregroundStyle(.orange)
                            Text("\(challenge.streak)").fontWeight(.bold)
                        }
                        .font(.subheadline)
                        .foregroundStyle(Color.txtPrimary)
                    }
                    Text("\(challenge.totalCompletions) victorias")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.txtTertiary)
                }
            }

            // 7-day mini bar chart
            if !recentLogs.isEmpty {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Array(recentLogs.enumerated()), id: \.offset) { _, log in
                        let target = max(1, challenge.challengeDailyTarget)
                        let ratio = challenge.challengeDailyTarget == 0
                            ? (log.count == 0 ? 1.0 : 0.1)
                            : min(1.0, Double(log.count) / Double(target * 2))
                        let isGood = challenge.challengeDailyTarget == 0 ? log.count == 0 : log.count <= challenge.challengeDailyTarget

                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(isGood ? Color.sage : Color.prioUrgent)
                                .opacity(0.7)
                                .frame(width: 16, height: max(4, 40 * ratio))
                            Text(log.date, format: .dateTime.weekday(.narrow))
                                .font(.system(size: 8))
                                .foregroundStyle(Color.txtTertiary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Today status + log button
            HStack {
                if let log = todayLog {
                    HStack(spacing: 6) {
                        Image(systemName: isWinToday ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .foregroundStyle(isWinToday ? Color.sage : Color.prioUrgent)
                        Text("Hoy: \(log.count) \(challenge.challengeType?.unit ?? "")")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.txtPrimary)
                    }
                } else {
                    Text("Sin registro de hoy")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.txtTertiary)
                }

                Spacer()

                Button(todayLog == nil ? "Registrar" : "Editar") { onLog() }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.bgBase)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.amber, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.amber.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Log Sheet

private struct LogChallengeSheet: View {
    let challenge: STRoutine
    @Binding var count: String
    @Binding var notes: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(challenge.title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.txtPrimary)
                    if let type = challenge.challengeType {
                        Text(type.askText)
                            .font(.subheadline)
                            .foregroundStyle(Color.txtSecondary)
                    }
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.txtTertiary)
                        .font(.title3)
                }.buttonStyle(.plain)
            }
            .padding(24)
            .background(Color.bgCard)

            Divider().background(Color.borderSubtle)

            VStack(spacing: 24) {
                // Big number input
                VStack(spacing: 8) {
                    TextField("0", text: $count)
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.txtPrimary)
                        .multilineTextAlignment(.center)
                        .textFieldStyle(.plain)
                        .frame(height: 80)

                    Text(challenge.challengeType?.unit ?? "veces")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.txtSecondary)

                    // Quick number buttons
                    HStack(spacing: 8) {
                        ForEach([0, 1, 2, 3, 5, 10], id: \.self) { n in
                            Button("\(n)") { count = "\(n)" }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(count == "\(n)" ? Color.bgBase : Color.txtSecondary)
                                .frame(width: 38, height: 38)
                                .background(
                                    count == "\(n)" ? Color.amber : Color.bgCardAlt,
                                    in: Circle()
                                )
                                .buttonStyle(.plain)
                        }
                    }
                }

                TextField("Notas (opcional)…", text: $notes, axis: .vertical)
                    .font(.subheadline)
                    .foregroundStyle(Color.txtPrimary)
                    .textFieldStyle(.plain)
                    .lineLimit(3...5)
                    .padding(12)
                    .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                Button("Guardar") { onSave() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.bgBase)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.amber, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .buttonStyle(.plain)
                    .disabled(count.isEmpty)
            }
            .padding(24)

            Spacer()
        }
        .frame(width: 360, height: 480)
        .background(Color.bgBase)
    }
}
