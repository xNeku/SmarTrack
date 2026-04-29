//
//  CalendarView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData

struct CalendarView: View {

    @Environment(\.modelContext) private var ctx
    @Query(sort: \STEvent.startDate) private var events: [STEvent]
    @Query(filter: #Predicate<STTask> { $0.dueDate != nil }) private var tasksWithDate: [STTask]
    @Environment(AppState.self) private var app

    @State private var selectedDate: Date = Date()
    @State private var displayedMonth: Date = Date()

    // MARK: - Computed

    private var eventsOnSelected: [STEvent] {
        events.filter { Calendar.current.isDate($0.startDate, inSameDayAs: selectedDate) }
            .sorted { $0.startDate < $1.startDate }
    }

    private var tasksOnSelected: [STTask] {
        tasksWithDate.filter {
            guard let d = $0.dueDate else { return false }
            return Calendar.current.isDate(d, inSameDayAs: selectedDate)
        }
    }

    private var datesWithContent: Set<String> {
        let cal = Calendar.current
        let ef  = events.map { cal.startOfDay(for: $0.startDate) }
        let tf  = tasksWithDate.compactMap { $0.dueDate }.map { cal.startOfDay(for: $0) }
        return Set((ef + tf).map { isoDay($0) })
    }

    // MARK: - Body

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            // ── Calendar Panel ─────────────────────────────────────
            VStack(spacing: 0) {
                monthHeader
                Divider()
                calendarGrid
                    .padding(16)
                Spacer()
            }
            .frame(width: 300)
            .background(Color.bgSurface)

            Divider()

            // ── Day Detail ─────────────────────────────────────────
            dayDetail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.bgBase)
        .toolbar {
            ToolbarItem {
                Button {
                    app.addItemType = .event
                    app.showAddItem = true
                } label: {
                    Label("New Event", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .navigationTitle("Calendar")
    }

    // MARK: - Month Header

    private var monthHeader: some View {
        HStack {
            Button { changeMonth(-1) } label: {
                Image(systemName: "chevron.left").font(.subheadline.weight(.semibold))
            }.buttonStyle(.plain)

            Spacer()
            Text(displayedMonth, format: .dateTime.month(.wide).year())
                .font(.headline)
            Spacer()

            Button { changeMonth(1) } label: {
                Image(systemName: "chevron.right").font(.subheadline.weight(.semibold))
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Grid

    private var calendarGrid: some View {
        let cal = Calendar.current
        let days = daysInMonth(displayedMonth)

        return VStack(spacing: 4) {
            // Weekday labels
            HStack {
                ForEach(["S","M","T","W","T","F","S"], id: \.self) { d in
                    Text(d)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.txtSecondary)
                        .frame(maxWidth: .infinity)
                }
            }
            // Cells
            ForEach(0..<6) { row in
                HStack(spacing: 4) {
                    ForEach(0..<7) { col in
                        let idx = row * 7 + col
                        if idx < days.count, let date = days[idx] {
                            DayCell(
                                date: date,
                                isSelected: cal.isDate(date, inSameDayAs: selectedDate),
                                isToday: cal.isDateInToday(date),
                                hasDot: datesWithContent.contains(isoDay(date))
                            )
                            .onTapGesture { selectedDate = date }
                        } else {
                            Color.clear.frame(maxWidth: .infinity).frame(height: 34)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Day Detail

    private var dayDetail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedDate, format: .dateTime.weekday(.wide))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.txtSecondary)
                            .textCase(.uppercase)
                        Text(selectedDate, format: .dateTime.day().month(.wide))
                            .font(.title2.weight(.bold))
                    }
                    Spacer()
                }
                .padding(.top, 4)

                // Events
                if !eventsOnSelected.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        STSectionHeader(title: "Events")
                        ForEach(eventsOnSelected) { event in
                            EventDetailRow(event: event) {
                                ctx.delete(event)
                            }
                        }
                    }
                }

                // Tasks
                if !tasksOnSelected.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        STSectionHeader(title: "Tasks Due")
                        ForEach(tasksOnSelected) { task in
                            TaskRow(task: task)
                        }
                    }
                }

                if eventsOnSelected.isEmpty && tasksOnSelected.isEmpty {
                    STEmptyState(
                        symbol: "calendar.badge.plus",
                        title: "Nothing here",
                        subtitle: "No events or tasks due on this day."
                    )
                    .frame(maxHeight: .infinity)
                }

                Spacer(minLength: 40)
            }
            .padding(24)
        }
    }

    // MARK: - Helpers

    private func changeMonth(_ delta: Int) {
        let cal = Calendar.current
        if let new = cal.date(byAdding: .month, value: delta, to: displayedMonth) {
            withAnimation(.spring(response: 0.3)) { displayedMonth = new }
        }
    }

    private func daysInMonth(_ month: Date) -> [Date?] {
        let cal       = Calendar.current
        let range     = cal.range(of: .day, in: .month, for: month)!
        let firstDay  = cal.date(from: cal.dateComponents([.year, .month], from: month))!
        let weekday   = cal.component(.weekday, from: firstDay) - 1   // 0-based

        var cells: [Date?] = Array(repeating: nil, count: weekday)
        for day in range {
            cells.append(cal.date(byAdding: .day, value: day - 1, to: firstDay))
        }
        while cells.count < 42 { cells.append(nil) }
        return cells
    }

    private func isoDay(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

// MARK: - DayCell

private struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let hasDot: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text(date, format: .dateTime.day())
                .font(.system(size: 13, weight: isToday ? .bold : .regular))
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background(
                    isSelected ? Color.sage : (isToday ? Color.sage.opacity(0.15) : Color.clear),
                    in: Circle()
                )
                .foregroundStyle(isSelected ? .white : (isToday ? Color.sage : .primary))

            Circle()
                .fill(Color.amber)
                .frame(width: 4, height: 4)
                .opacity(hasDot ? 1 : 0)
        }
    }
}

// MARK: - EventDetailRow

private struct EventDetailRow: View {
    let event: STEvent
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(hex: event.color.hex))
                .frame(width: 4)
                .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.subheadline.weight(.medium))
                Text(event.formattedTime)
                    .font(.caption)
                    .foregroundStyle(Color.txtSecondary)
                if !event.location.isEmpty {
                    Label(event.location, systemImage: "mappin")
                        .font(.caption)
                        .foregroundStyle(Color.txtSecondary)
                }
            }

            Spacer()

            if event.isHappeningNow {
                PillBadge(label: "Now", color: .sage)
            }

            Button(role: .destructive) { onDelete() } label: {
                Image(systemName: "trash").foregroundStyle(.red).font(.caption)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.borderNormal, lineWidth: 1)
        )
    }
}
