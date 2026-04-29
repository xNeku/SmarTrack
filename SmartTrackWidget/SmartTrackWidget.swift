//
//  SmartTrackWidget.swift
//  SmartTrackWidget Extension
//

import WidgetKit
import SwiftUI

// MARK: - Provider

struct SmarTrackProvider: TimelineProvider {

    func placeholder(in context: Context) -> SmarTrackWidgetEntry {
        SmarTrackWidgetEntry(date: Date(), data: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SmarTrackWidgetEntry) -> Void) {
        completion(SmarTrackWidgetEntry(date: Date(), data: .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SmarTrackWidgetEntry>) -> Void) {
        let entry    = SmarTrackWidgetEntry(date: Date(), data: .load())
        let nextDate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(nextDate)))
    }
}

// MARK: - Entry

struct SmarTrackWidgetEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
}

// MARK: - Views

struct SmartTrackWidgetEntryView: View {
    var entry: SmarTrackWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall:  SmallView(data: entry.data)
        case .systemMedium: MediumView(data: entry.data)
        default:            MediumView(data: entry.data)
        }
    }
}

// MARK: - Small Widget

private struct SmallView: View {
    let data: WidgetData
    private var pending: [WidgetTask] { data.tasks.filter { !$0.isCompleted && $0.isDueToday } }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack(spacing: 5) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.blue)
                    .font(.caption.weight(.bold))
                Text("SmarTrack")
                    .font(.caption.weight(.bold))
            }

            Spacer()

            // Task count
            Text("\(pending.count)")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text(pending.count == 1 ? "task left" : "tasks left")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            // Routines
            HStack(spacing: 4) {
                Image(systemName: "arrow.clockwise")
                    .font(.caption2)
                Text("\(data.routinesDone)/\(data.routinesTotal)")
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(.secondary)

            // Next event
            if let title = data.nextEventTitle, let time = data.nextEventTime {
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption2)
                    Text(time, style: .time)
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(.blue)
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            Color(red: 0.06, green: 0.06, blue: 0.09)
        }
    }
}

// MARK: - Medium Widget

private struct MediumView: View {
    let data: WidgetData
    private var pending: [WidgetTask] { data.tasks.filter { !$0.isCompleted && $0.isDueToday } }
    private var completed: [WidgetTask] { data.tasks.filter { $0.isCompleted && $0.isDueToday } }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {

            // ── Left panel ─────────────────────────────────────────
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.blue)
                        .font(.subheadline.weight(.bold))
                    Text("SmarTrack")
                        .font(.subheadline.weight(.bold))
                }

                Spacer()

                Text("\(pending.count)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                Text(pending.count == 1 ? "task left" : "tasks left")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                // Routines pill
                HStack(spacing: 4) {
                    Image(systemName: data.routinesDone == data.routinesTotal && data.routinesTotal > 0 ? "checkmark.circle.fill" : "arrow.clockwise")
                        .font(.caption2)
                        .foregroundStyle(data.routinesDone == data.routinesTotal && data.routinesTotal > 0 ? Color.green : Color.secondary)
                    Text("\(data.routinesDone)/\(data.routinesTotal) routines")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                // Next event
                if let title = data.nextEventTitle, let time = data.nextEventTime {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").font(.caption2)
                        Text(time, style: .time).font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(.blue)
                }
            }
            .frame(width: 110)
            .padding(.leading, 14)
            .padding(.vertical, 14)

            // Divider
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 1)
                .padding(.vertical, 10)

            // ── Right panel: task list ─────────────────────────────
            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(pending.prefix(4))) { task in
                    TaskPillRow(task: task)
                }
                if pending.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.yellow)
                        Text("All done for today!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
                if pending.count > 4 {
                    Text("+ \(pending.count - 4) more")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.3))
                        .padding(.top, 2)
                }
                Spacer()
            }
            .padding(.leading, 10)
            .padding(.trailing, 14)
            .padding(.vertical, 14)
        }
        .containerBackground(for: .widget) {
            Color(red: 0.06, green: 0.06, blue: 0.09)
        }
    }
}

private struct TaskPillRow: View {
    let task: WidgetTask

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .stroke(priorityColor, lineWidth: 1.5)
                .frame(width: 8, height: 8)
            Text(task.title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
        }
    }

    private var priorityColor: Color {
        switch task.priority {
        case "Urgent": return Color(red: 1, green: 0.23, blue: 0.19)
        case "High":   return Color(red: 1, green: 0.58, blue: 0)
        case "Medium": return Color(red: 1, green: 0.8,  blue: 0)
        default:       return Color(red: 0, green: 0.48, blue: 1)
        }
    }
}

// MARK: - Widget Declaration

struct SmartTrackWidget: Widget {
    let kind = "SmartTrackWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SmarTrackProvider()) { entry in
            SmartTrackWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("SmarTrack")
        .description("Your tasks and routines at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    SmartTrackWidget()
} timeline: {
    SmarTrackWidgetEntry(date: .now, data: .placeholder)
}

#Preview(as: .systemMedium) {
    SmartTrackWidget()
} timeline: {
    SmarTrackWidgetEntry(date: .now, data: .placeholder)
}
