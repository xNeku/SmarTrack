//
//  RoutinesView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData

struct RoutinesView: View {

    @Environment(\.modelContext) private var ctx
    @Query(sort: \STRoutine.createdAt) private var routines: [STRoutine]
    @Environment(AppState.self) private var app

    private var todayRoutines: [STRoutine] { routines.filter { $0.isActive && $0.isDueToday } }
    private var otherRoutines: [STRoutine] { routines.filter { !($0.isActive && $0.isDueToday) } }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20, pinnedViews: .sectionHeaders) {
                // ── Today ──────────────────────────────────────────────
                if !todayRoutines.isEmpty {
                    Section {
                        VStack(spacing: 8) {
                            ForEach(todayRoutines) { r in
                                RoutineCard(routine: r)
                            }
                        }
                    } header: {
                        STSectionHeader(title: "Due Today")
                            .padding(.horizontal, 24)
                            .padding(.vertical, 6)
                            .background(Color.bgBase)
                    }
                }

                // ── All Routines ───────────────────────────────────────
                if !otherRoutines.isEmpty {
                    Section {
                        VStack(spacing: 8) {
                            ForEach(otherRoutines) { r in
                                RoutineCard(routine: r)
                            }
                        }
                    } header: {
                        STSectionHeader(title: "All Routines")
                            .padding(.horizontal, 24)
                            .padding(.vertical, 6)
                            .background(Color.bgBase)
                    }
                }

                if routines.isEmpty {
                    STEmptyState(
                        symbol: "arrow.clockwise.circle",
                        title: "No routines yet",
                        subtitle: "Add recurring habits to track streaks\nand build consistency."
                    )
                }

                Spacer(minLength: 40)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .background(Color.bgBase)
        .toolbar {
            ToolbarItem {
                Button {
                    app.addItemType = .routine
                    app.showAddItem = true
                } label: {
                    Label("New Routine", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .navigationTitle("Routines")
    }
}

// MARK: - RoutineCard

private struct RoutineCard: View {
    @Bindable var routine: STRoutine
    @Environment(\.modelContext) private var ctx

    private var progressColor: Color {
        routine.isCompletedToday ? .sage : Color.txtTertiary
    }

    var body: some View {
        HStack(spacing: 14) {
            // Complete toggle
            Button {
                withAnimation(.spring(response: 0.3)) {
                    if routine.isCompletedToday { routine.resetToday() }
                    else { routine.markCompleted() }
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(routine.isCompletedToday ? Color.sage.opacity(0.15) : Color.txtTertiary.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: routine.isCompletedToday ? "checkmark" : routine.frequency.symbol)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(progressColor)
                }
            }
            .buttonStyle(.plain)

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(routine.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.txtPrimary)

                HStack(spacing: 8) {
                    Label(routine.frequency.subtitle, systemImage: routine.frequency.symbol)
                        .font(.caption)
                        .foregroundStyle(Color.txtSecondary)

                    if let time = routine.scheduledTimeForToday {
                        Text("·")
                            .foregroundStyle(Color.txtTertiary)
                        Text(time, style: .time)
                            .font(.caption)
                            .foregroundStyle(Color.txtTertiary)
                    }
                }
            }

            Spacer()

            // Stats
            VStack(alignment: .trailing, spacing: 4) {
                if routine.streak > 1 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("\(routine.streak)")
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                }
                Text("\(routine.totalCompletions) total")
                    .font(.caption2)
                    .foregroundStyle(Color.txtTertiary)
            }

            // Active toggle
            Toggle("", isOn: $routine.isActive)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .padding(14)
        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.borderNormal, lineWidth: 1)
        )
        .opacity(routine.isActive ? 1 : 0.5)
    }
}
