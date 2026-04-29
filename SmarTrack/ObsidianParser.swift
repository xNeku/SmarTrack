//
//  ObsidianParser.swift
//  SmarTrack
//
//  Parses a markdown file written in a simple SmarTrack format.
//
//  ─── FORMAT REFERENCE ────────────────────────────────────────────
//
//  ## Tasks
//  - [ ] Buy groceries @due(2026-05-01) #priority(high) #category(personal)
//  - [x] Send report @due(2026-04-28) #priority(urgent) #category(work)
//
//  ## Events
//  - Team sync | 2026-04-29 10:00 | 2026-04-29 11:00 | Zoom
//  - Dentist    | 2026-04-30 09:00 | 2026-04-30 09:30
//
//  ## Routines
//  - Morning run   | daily    | 07:00
//  - Weekly review | weekly   | 18:00
//  - Gym           | custom   | 06:30 | 2,4,6   (weekdays: Mon=2, Wed=4, Fri=6)
//
//  ─────────────────────────────────────────────────────────────────

import Foundation

struct ObsidianParser {

    // MARK: - Result types

    struct ParsedTask {
        let title: String
        let isCompleted: Bool
        let dueDate: Date?
        let priority: TaskPriority
        let category: TaskCategory
        let tags: [String]
    }

    struct ParsedEvent {
        let title: String
        let startDate: Date
        let endDate: Date
        let location: String
    }

    struct ParsedRoutine {
        let title: String
        let frequency: RoutineFrequency
        let scheduledTime: Date?
        let customDays: [Int]
    }

    struct ParseResult {
        var tasks: [ParsedTask]    = []
        var events: [ParsedEvent]  = []
        var routines: [ParsedRoutine] = []
    }

    // MARK: - Entry point

    static func parse(markdown: String) -> ParseResult {
        var result = ParseResult()
        var section: Section = .none

        for rawLine in markdown.components(separatedBy: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            if line.lowercased().hasPrefix("## task")   { section = .tasks;    continue }
            if line.lowercased().hasPrefix("## tarea")  { section = .tasks;    continue }
            if line.lowercased().hasPrefix("## event")  { section = .events;   continue }
            if line.lowercased().hasPrefix("## evento") { section = .events;   continue }
            if line.lowercased().hasPrefix("## routin") { section = .routines; continue }
            if line.lowercased().hasPrefix("## rutin")  { section = .routines; continue }
            if line.hasPrefix("## ")                    { section = .none;     continue }

            switch section {
            case .tasks:    if let t = parseTask(line)    { result.tasks.append(t) }
            case .events:   if let e = parseEvent(line)   { result.events.append(e) }
            case .routines: if let r = parseRoutine(line) { result.routines.append(r) }
            case .none:     break
            }
        }
        return result
    }

    // MARK: - Private parsers

    private static func parseTask(_ line: String) -> ParsedTask? {
        let completed: Bool
        var rest: String

        if line.hasPrefix("- [x] ") || line.hasPrefix("- [X] ") {
            completed = true;  rest = String(line.dropFirst(6))
        } else if line.hasPrefix("- [ ] ") {
            completed = false; rest = String(line.dropFirst(6))
        } else {
            return nil
        }

        var dueDate: Date?
        var priority: TaskPriority = .medium
        var category: TaskCategory = .personal
        var tags: [String]         = []

        // @due(YYYY-MM-DD)
        rest = extractPattern(#"@due\([^)]+\)"#, from: &rest) { match in
            let dateStr = match
                .replacingOccurrences(of: "@due(", with: "")
                .replacingOccurrences(of: ")",     with: "")
            dueDate = iso8601(dateStr)
        }

        // #priority(level)
        rest = extractPattern(#"#priority\([^)]+\)"#, from: &rest) { match in
            let val = match
                .replacingOccurrences(of: "#priority(", with: "")
                .replacingOccurrences(of: ")",          with: "")
            priority = TaskPriority(rawValue: val.capitalized) ?? .medium
        }

        // #category(cat)
        rest = extractPattern(#"#category\([^)]+\)"#, from: &rest) { match in
            let val = match
                .replacingOccurrences(of: "#category(", with: "")
                .replacingOccurrences(of: ")",           with: "")
            category = TaskCategory(rawValue: val.capitalized) ?? .personal
        }

        // remaining #tags
        if let regex = try? NSRegularExpression(pattern: #"#(\w+)"#) {
            let ns = rest as NSString
            let matches = regex.matches(in: rest, range: NSRange(location: 0, length: ns.length))
            for m in matches.reversed() {
                if let r1 = Range(m.range(at: 1), in: rest) { tags.append(String(rest[r1])) }
                if let r0 = Range(m.range,         in: rest) { rest.removeSubrange(r0) }
            }
        }

        let title = rest.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return nil }
        return ParsedTask(title: title, isCompleted: completed, dueDate: dueDate,
                          priority: priority, category: category, tags: tags)
    }

    private static func parseEvent(_ line: String) -> ParsedEvent? {
        guard line.hasPrefix("- ") else { return nil }
        let parts = String(line.dropFirst(2)).components(separatedBy: " | ")
        guard parts.count >= 3 else { return nil }

        let title = parts[0].trimmingCharacters(in: .whitespaces)
        let fmt   = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd HH:mm"

        guard
            let start = fmt.date(from: parts[1].trimmingCharacters(in: .whitespaces)),
            let end   = fmt.date(from: parts[2].trimmingCharacters(in: .whitespaces))
        else { return nil }

        let location = parts.count > 3 ? parts[3].trimmingCharacters(in: .whitespaces) : ""
        return ParsedEvent(title: title, startDate: start, endDate: end, location: location)
    }

    private static func parseRoutine(_ line: String) -> ParsedRoutine? {
        guard line.hasPrefix("- ") else { return nil }
        let parts = String(line.dropFirst(2)).components(separatedBy: " | ")
        guard parts.count >= 2 else { return nil }

        let title    = parts[0].trimmingCharacters(in: .whitespaces)
        let freqStr  = parts[1].trimmingCharacters(in: .whitespaces)
        let freq     = RoutineFrequency(rawValue: freqStr.capitalized) ?? .daily

        var time: Date?
        if parts.count >= 3 {
            let tf = DateFormatter(); tf.dateFormat = "HH:mm"
            time = tf.date(from: parts[2].trimmingCharacters(in: .whitespaces))
        }

        var days: [Int] = []
        if freq == .custom, parts.count >= 4 {
            days = parts[3]
                .components(separatedBy: ",")
                .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        }

        return ParsedRoutine(title: title, frequency: freq, scheduledTime: time, customDays: days)
    }

    // MARK: - Helpers

    private enum Section { case none, tasks, events, routines }

    private static func iso8601(_ str: String) -> Date? {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: str)
    }

    /// Finds first match of `pattern` in `string`, calls `handler` with the matched substring,
    /// removes the match from the string, and returns the modified string.
    @discardableResult
    private static func extractPattern(
        _ pattern: String,
        from string: inout String,
        handler: (String) -> Void
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: string, range: NSRange(string.startIndex..., in: string)),
              let range = Range(match.range, in: string)
        else { return string }

        handler(String(string[range]))
        string.removeSubrange(range)
        return string
    }
}
