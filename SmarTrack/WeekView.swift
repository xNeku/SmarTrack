//
//  WeekView.swift
//  SmarTrack — Perezoso Edition
//
//  Weekly time-grid showing events + tasks-with-due-time across 7 days.
//  Columns = days, rows = hours (6 AM → 11 PM).
//

import SwiftUI
import SwiftData

struct WeekView: View {

    @Environment(\.modelContext) private var ctx
    @Query(sort: \STEvent.startDate) private var events: [STEvent]
    @Query(filter: #Predicate<STTask> { $0.dueDate != nil }) private var tasksWithDate: [STTask]
    @Environment(AppState.self) private var app

    // Range of hours shown
    private let startHour = 6
    private let endHour   = 23
    private let hourH: CGFloat = 56      // pixel height per hour slot
    private let timeColW: CGFloat = 44   // left time label column
    private let dayColW: CGFloat = 110   // each day column

    @State private var weekOffset: Int = 0   // 0 = current week, -1 = last, +1 = next

    // MARK: - Week dates

    private var weekDates: [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekday = cal.component(.weekday, from: today)
        // Start from Monday (weekday 2)
        let daysToMon = (weekday == 1) ? -6 : -(weekday - 2)
        let monday = cal.date(byAdding: .day, value: daysToMon + weekOffset * 7, to: today)!
        return (0..<7).map { cal.date(byAdding: .day, value: $0, to: monday)! }
    }

    private var weekLabel: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "d MMM"
        guard let first = weekDates.first, let last = weekDates.last else { return "" }
        return "\(fmt.string(from: first)) – \(fmt.string(from: last))"
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            weekHeader
            Divider().background(Color.borderSubtle)
            dayHeaders
            Divider().background(Color.borderSubtle)
            ScrollView([.vertical, .horizontal], showsIndicators: true) {
                timeGrid
            }
        }
        .background(Color.bgBase)
        .toolbar {
            ToolbarItem {
                Button {
                    app.addItemType = .event
                    app.showAddItem = true
                } label: {
                    Label("Nuevo evento", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .navigationTitle("Semana")
    }

    // MARK: - Week header (nav)

    private var weekHeader: some View {
        HStack(spacing: 16) {
            Button { withAnimation(.spring(response: 0.3)) { weekOffset -= 1 } } label: {
                Image(systemName: "chevron.left").font(.subheadline.weight(.semibold))
            }.buttonStyle(.plain).foregroundStyle(Color.txtSecondary)

            Text(weekLabel)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.txtPrimary)
                .frame(minWidth: 160)

            Button { withAnimation(.spring(response: 0.3)) { weekOffset += 1 } } label: {
                Image(systemName: "chevron.right").font(.subheadline.weight(.semibold))
            }.buttonStyle(.plain).foregroundStyle(Color.txtSecondary)

            if weekOffset != 0 {
                Button("Hoy") { withAnimation { weekOffset = 0 } }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.sage)
                    .buttonStyle(.plain)
            }

            Spacer()

            // Legend
            HStack(spacing: 10) {
                legendDot(color: .sage, label: "Evento")
                legendDot(color: .amber, label: "Tarea")
                legendDot(color: .steel, label: "Rutina")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(.system(size: 10)).foregroundStyle(Color.txtTertiary)
        }
    }

    // MARK: - Day column headers

    private var dayHeaders: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let dayLabels = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]

        return HStack(spacing: 0) {
            // Spacer for time column
            Color.clear.frame(width: timeColW)

            ForEach(0..<7, id: \.self) { idx in
                let date = weekDates[idx]
                let isToday = cal.isDate(date, inSameDayAs: today)
                let dayNum = cal.component(.day, from: date)

                VStack(spacing: 3) {
                    Text(dayLabels[idx])
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(isToday ? Color.sage : Color.txtTertiary)
                        .textCase(.uppercase)
                        .tracking(0.8)
                    Text("\(dayNum)")
                        .font(.system(size: 15, weight: isToday ? .bold : .regular, design: .rounded))
                        .foregroundStyle(isToday ? Color.bgBase : Color.txtPrimary)
                        .frame(width: 26, height: 26)
                        .background(isToday ? Color.sage : Color.clear, in: Circle())
                }
                .frame(width: dayColW)
                .padding(.vertical, 8)
            }
        }
        .background(Color.bgSurface)
    }

    // MARK: - Time Grid

    private var timeGrid: some View {
        let totalH = CGFloat(endHour - startHour + 1) * hourH
        let totalW = timeColW + dayColW * 7

        return ZStack(alignment: .topLeading) {
            // Hour rows background
            VStack(spacing: 0) {
                ForEach(startHour...endHour, id: \.self) { hour in
                    HStack(spacing: 0) {
                        // Time label
                        Text(hourLabel(hour))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.txtTertiary)
                            .frame(width: timeColW, alignment: .trailing)
                            .padding(.trailing, 8)

                        // Grid line across all days
                        Rectangle()
                            .fill(Color.borderSubtle)
                            .frame(height: 1)
                            .frame(maxWidth: .infinity)
                    }
                    .frame(height: hourH)
                }
            }
            .frame(width: totalW, height: totalH + hourH)

            // Vertical day dividers
            HStack(spacing: 0) {
                Color.clear.frame(width: timeColW)
                ForEach(0..<7, id: \.self) { _ in
                    Rectangle()
                        .fill(Color.borderSubtle)
                        .frame(width: 1)
                        .frame(height: totalH + hourH)
                    Color.clear.frame(width: dayColW - 1)
                }
            }

            // Current time indicator
            if weekOffset == 0 {
                currentTimeLine
            }

            // Events
            ForEach(events) { event in
                if let dayIdx = weekDates.firstIndex(where: {
                    Calendar.current.isDate($0, inSameDayAs: event.startDate)
                }) {
                    eventBlock(event: event, dayIdx: dayIdx)
                }
            }

            // Tasks (shown as 30-min blocks at their due time)
            ForEach(tasksWithDate) { task in
                if let due = task.dueDate,
                   let dayIdx = weekDates.firstIndex(where: {
                       Calendar.current.isDate($0, inSameDayAs: due)
                   }) {
                    taskBlock(task: task, due: due, dayIdx: dayIdx)
                }
            }
        }
        .frame(width: totalW, height: totalH + hourH)
    }

    // MARK: - Current time line

    private var currentTimeLine: some View {
        let cal = Calendar.current
        let now = Date()
        let todayIdx = weekDates.firstIndex(where: { cal.isDate($0, inSameDayAs: now) }) ?? -1
        guard todayIdx >= 0 else { return AnyView(EmptyView()) }

        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let y = CGFloat(hour - startHour) * hourH + CGFloat(minute) / 60 * hourH

        return AnyView(
            HStack(spacing: 0) {
                Color.clear.frame(width: timeColW + dayColW * CGFloat(todayIdx))
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.prioUrgent.opacity(0.8))
                        .frame(width: dayColW, height: 1.5)
                    Circle()
                        .fill(Color.prioUrgent)
                        .frame(width: 7, height: 7)
                        .offset(x: -3)
                }
                Spacer()
            }
            .offset(y: y)
        )
    }

    // MARK: - Event block

    private func eventBlock(event: STEvent, dayIdx: Int) -> some View {
        let cal = Calendar.current
        let sh = cal.component(.hour, from: event.startDate)
        let sm = cal.component(.minute, from: event.startDate)
        let eh = cal.component(.hour, from: event.endDate)
        let em = cal.component(.minute, from: event.endDate)

        let startY = CGFloat(sh - startHour) * hourH + CGFloat(sm) / 60 * hourH
        let duration = max(CGFloat(eh - sh) * hourH + CGFloat(em - sm) / 60 * hourH, 22)
        let xOffset = timeColW + dayColW * CGFloat(dayIdx) + 2

        return VStack(alignment: .leading, spacing: 2) {
            Text(event.title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.bgBase)
                .lineLimit(2)
            if duration > 36 {
                Text(event.formattedTime)
                    .font(.system(size: 9))
                    .foregroundStyle(Color.bgBase.opacity(0.75))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 3)
        .frame(width: dayColW - 4, height: duration, alignment: .topLeading)
        .background(Color(hex: event.color.hex), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .offset(x: xOffset, y: startY)
    }

    // MARK: - Task block (30-min pill at due time)

    private func taskBlock(task: STTask, due: Date, dayIdx: Int) -> some View {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: due)
        let minute = cal.component(.minute, from: due)

        let y = CGFloat(hour - startHour) * hourH + CGFloat(minute) / 60 * hourH
        let xOffset = timeColW + dayColW * CGFloat(dayIdx) + 2

        return HStack(spacing: 3) {
            Circle()
                .fill(task.priority.accentColor)
                .frame(width: 5, height: 5)
            Text(task.title)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color.txtPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 3)
        .frame(width: dayColW - 4, height: 20, alignment: .leading)
        .background(task.priority.accentColor.opacity(0.18), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .stroke(task.priority.accentColor.opacity(0.4), lineWidth: 1)
        )
        .offset(x: xOffset, y: y)
    }

    // MARK: - Helpers

    private func hourLabel(_ hour: Int) -> String {
        let h = hour % 12 == 0 ? 12 : hour % 12
        let suffix = hour < 12 ? "am" : "pm"
        return "\(h)\(suffix)"
    }
}
