//
//  AddItemView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData

struct AddItemView: View {

    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var notifications = NotificationManager.shared

    var initialType: AddItemType

    @State private var tab: AddItemType

    init(initialType: AddItemType = .task) {
        self.initialType = initialType
        self._tab = State(initialValue: initialType)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 0) {
                ForEach([AddItemType.task, .routine, .event, .challenge], id: \.self) { type in
                    Button { withAnimation(.spring(response: 0.3)) { tab = type } } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tabSymbol(type))
                                .font(.system(size: 14))
                            Text(tabLabel(type))
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(tab == type ? Color.sage : Color.txtTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(tab == type ? Color.sage.opacity(0.08) : Color.clear)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(Color.bgCard)

            Divider().background(Color.borderSubtle)

            Group {
                switch tab {
                case .task:      AddTaskForm(onSave: { dismiss() })
                case .routine:   AddRoutineForm(onSave: { dismiss() })
                case .event:     AddEventForm(onSave: { dismiss() })
                case .challenge: AddChallengeForm(onSave: { dismiss() })
                }
            }
            .transition(.opacity)
        }
        .frame(width: 500)
        .background(Color.bgBase)
    }

    private func tabSymbol(_ t: AddItemType) -> String {
        switch t {
        case .task: return "checkmark.circle.fill"
        case .routine: return "arrow.clockwise.circle.fill"
        case .event: return "calendar.circle.fill"
        case .challenge: return "flame.circle.fill"
        }
    }
    private func tabLabel(_ t: AddItemType) -> String {
        switch t {
        case .task: return "Tarea"; case .routine: return "Rutina"
        case .event: return "Evento"; case .challenge: return "Reto"
        }
    }
}

// MARK: - Add Task Form

private struct AddTaskForm: View {
    @Environment(\.modelContext) private var ctx
    var onSave: () -> Void

    @State private var title: String          = ""
    @State private var notes: String          = ""
    @State private var hasDueDate: Bool       = false
    @State private var dueDate: Date          = Date()
    @State private var priority: TaskPriority = .medium
    @State private var category: TaskCategory = .personal
    @State private var tagInput: String       = ""
    @State private var tags: [String]         = []

    var body: some View {
        Form {
            Section {
                TextField("Task title", text: $title)
                    .font(.title3.weight(.medium))
                    .textFieldStyle(.plain)
                TextField("Notes (optional)", text: $notes, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(3...6)
                    .foregroundStyle(Color.txtSecondary)
            }

            Section("Priority & Category") {
                Picker("Priority", selection: $priority) {
                    ForEach(TaskPriority.allCases, id: \.self) { p in
                        Label(p.rawValue, systemImage: p.symbol).tag(p)
                    }
                }
                Picker("Category", selection: $category) {
                    ForEach(TaskCategory.allCases, id: \.self) { c in
                        Label(c.rawValue, systemImage: c.symbol).tag(c)
                    }
                }
            }

            Section("Due Date") {
                Toggle("Set due date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Date & Time", selection: $dueDate)
                        .datePickerStyle(.compact)
                }
            }

            Section("Tags") {
                HStack {
                    TextField("Add tag…", text: $tagInput)
                        .textFieldStyle(.plain)
                        .onSubmit { addTag() }
                    Button("Add") { addTag() }
                        .disabled(tagInput.isEmpty)
                }
                if !tags.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(tags, id: \.self) { tag in
                            HStack(spacing: 4) {
                                Text("#\(tag)")
                                    .font(.caption.weight(.medium))
                                Button { tags.removeAll { $0 == tag } } label: {
                                    Image(systemName: "xmark").font(.caption2)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Color.sage.opacity(0.12), in: Capsule())
                            .foregroundStyle(Color.sage)
                        }
                    }
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Cancel") { onSave() }
                    Button("Add Task") { save() }
                        .buttonStyle(.borderedProminent)
                        .disabled(title.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }

    private func addTag() {
        let t = tagInput.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "#", with: "")
        guard !t.isEmpty, !tags.contains(t) else { return }
        tags.append(t)
        tagInput = ""
    }

    private func save() {
        let task = STTask(
            title: title,
            notes: notes,
            dueDate: hasDueDate ? dueDate : nil,
            priority: priority,
            category: category,
            tags: tags
        )
        ctx.insert(task)
        if hasDueDate {
            NotificationManager.shared.scheduleTaskReminder(for: task)
        }
        onSave()
    }
}

// MARK: - Add Routine Form

private struct AddRoutineForm: View {
    @Environment(\.modelContext) private var ctx
    var onSave: () -> Void

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var frequency: RoutineFrequency = .daily
    @State private var schedulingMode: SchedulingMode = .flexible
    @State private var fixedTime: Date = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var customDays: Set<Int> = []
    @State private var variableTimes: [Int: Date] = [:]   // weekday → time

    private let weekdayLabels = ["D","L","M","X","J","V","S"]
    private let weekdayFull   = ["Dom","Lun","Mar","Mié","Jue","Vie","Sáb"]

    var body: some View {
        Form {
            Section {
                TextField("Nombre de la rutina", text: $title)
                    .font(.system(size: 16, weight: .semibold)).textFieldStyle(.plain)
                    .foregroundStyle(Color.txtPrimary)
                TextField("Notas (opcional)", text: $notes)
                    .textFieldStyle(.plain).foregroundStyle(Color.txtSecondary)
            }

            Section("Frecuencia") {
                Picker("Repetir", selection: $frequency) {
                    ForEach(RoutineFrequency.allCases, id: \.self) { f in
                        Label(f.rawValue, systemImage: f.symbol).tag(f)
                    }
                }
                if frequency == .custom {
                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { day in
                            let sel = customDays.contains(day)
                            Button(weekdayLabels[day - 1]) {
                                if sel { customDays.remove(day) } else { customDays.insert(day) }
                            }
                            .font(.caption.weight(.semibold))
                            .frame(width: 32, height: 32)
                            .background(sel ? Color.sage : Color.bgCardAlt, in: Circle())
                            .foregroundStyle(sel ? Color.bgBase : Color.txtSecondary)
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Horario".uppercased())
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(Color.txtTertiary).tracking(1)

                    HStack(spacing: 8) {
                        ForEach(SchedulingMode.allCases, id: \.self) { mode in
                            Button {
                                withAnimation(.spring(response: 0.3)) { schedulingMode = mode }
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: mode.symbol).font(.system(size: 14))
                                    Text(mode.rawValue).font(.system(size: 10, weight: .medium))
                                }
                                .foregroundStyle(schedulingMode == mode ? Color.bgBase : Color.txtSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(schedulingMode == mode ? Color.sage : Color.bgCardAlt,
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(schedulingMode.description)
                        .font(.caption).foregroundStyle(Color.txtTertiary)

                    if schedulingMode == .fixed {
                        DatePicker("Hora fija", selection: $fixedTime, displayedComponents: .hourAndMinute)
                    } else if schedulingMode == .variable {
                        VStack(spacing: 8) {
                            ForEach(2...6, id: \.self) { day in  // Mon-Fri
                                HStack {
                                    Text(weekdayFull[day - 1])
                                        .font(.system(size: 12)).foregroundStyle(Color.txtSecondary)
                                        .frame(width: 40, alignment: .leading)
                                    Spacer()
                                    if let _ = variableTimes[day] {
                                        DatePicker("", selection: Binding(
                                            get: { variableTimes[day] ?? fixedTime },
                                            set: { variableTimes[day] = $0 }
                                        ), displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        Button { variableTimes.removeValue(forKey: day) } label: {
                                            Image(systemName: "xmark").font(.caption).foregroundStyle(Color.txtTertiary)
                                        }.buttonStyle(.plain)
                                    } else {
                                        Button("+ Añadir") { variableTimes[day] = fixedTime }
                                            .font(.system(size: 11)).foregroundStyle(Color.sage).buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Cancelar") { onSave() }.foregroundStyle(Color.txtSecondary)
                    Button("Añadir Rutina") { save() }
                        .buttonStyle(.borderedProminent).tint(Color.sage).disabled(title.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }

    private func save() {
        let routine = STRoutine(
            title: title, notes: notes,
            frequency: frequency,
            schedulingMode: schedulingMode,
            scheduledTime: schedulingMode == .fixed ? fixedTime : nil,
            customDays: Array(customDays)
        )
        // Store variable times as "HH:mm" strings
        if schedulingMode == .variable {
            let fmt = DateFormatter(); fmt.dateFormat = "HH:mm"
            routine.variableTimes = Dictionary(uniqueKeysWithValues: variableTimes.map { ($0.key, fmt.string(from: $0.value)) })
        }
        ctx.insert(routine)
        if schedulingMode != .flexible {
            NotificationManager.shared.scheduleRoutineReminder(for: routine)
        }
        onSave()
    }
}

// MARK: - Add Challenge Form

private struct AddChallengeForm: View {
    @Environment(\.modelContext) private var ctx
    var onSave: () -> Void

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var challengeType: ChallengeType = .quitSmoking
    @State private var dailyTarget: Int = 0
    @State private var wantsTarget: Bool = false
    @State private var frequency: RoutineFrequency = .daily

    var body: some View {
        Form {
            Section {
                TextField("Nombre del reto", text: $title)
                    .font(.system(size: 16, weight: .semibold)).textFieldStyle(.plain)
                    .foregroundStyle(Color.txtPrimary)
                TextField("Notas (opcional)", text: $notes)
                    .textFieldStyle(.plain).foregroundStyle(Color.txtSecondary)
            }

            Section("Tipo de reto") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(ChallengeType.allCases, id: \.self) { type in
                        Button {
                            withAnimation { challengeType = type }
                            if title.isEmpty { title = type.rawValue }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: type.symbol).font(.system(size: 14))
                                Text(type.rawValue).font(.system(size: 12, weight: .medium)).lineLimit(1)
                            }
                            .foregroundStyle(challengeType == type ? Color.bgBase : Color.txtSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(challengeType == type ? Color.amber : Color.bgCardAlt,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section("Objetivo diario") {
                Toggle("Reducir gradualmente (no cero)", isOn: $wantsTarget)
                if wantsTarget {
                    Stepper("Máx \(dailyTarget) \(challengeType.unit)/día", value: $dailyTarget, in: 1...50)
                } else {
                    Text("Meta: cero \(challengeType.unit) al día")
                        .font(.subheadline).foregroundStyle(Color.txtSecondary)
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Cancelar") { onSave() }.foregroundStyle(Color.txtSecondary)
                    Button("Crear Reto") { save() }
                        .buttonStyle(.borderedProminent).tint(Color.amber).disabled(title.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }

    private func save() {
        let challenge = STRoutine(
            title: title, notes: notes,
            frequency: frequency,
            schedulingMode: .flexible,
            isChallenge: true,
            challengeType: challengeType,
            challengeDailyTarget: wantsTarget ? dailyTarget : 0
        )
        challenge.challengeStartDate = Date()
        ctx.insert(challenge)
        onSave()
    }
}

// MARK: - Add Event Form

private struct AddEventForm: View {
    @Environment(\.modelContext) private var ctx
    var onSave: () -> Void

    @State private var title: String       = ""
    @State private var notes: String       = ""
    @State private var startDate: Date     = Date()
    @State private var endDate: Date       = Date().addingTimeInterval(3600)
    @State private var isAllDay: Bool      = false
    @State private var location: String    = ""
    @State private var color: EventColor   = .blue

    var body: some View {
        Form {
            Section {
                TextField("Event title", text: $title)
                    .font(.title3.weight(.medium))
                    .textFieldStyle(.plain)
                TextField("Notes (optional)", text: $notes)
                    .textFieldStyle(.plain)
                    .foregroundStyle(Color.txtSecondary)
            }

            Section("When") {
                Toggle("All Day", isOn: $isAllDay)
                DatePicker("Start", selection: $startDate,
                           displayedComponents: isAllDay ? .date : [.date, .hourAndMinute])
                DatePicker("End", selection: $endDate,
                           in: startDate...,
                           displayedComponents: isAllDay ? .date : [.date, .hourAndMinute])
            }

            Section("Details") {
                TextField("Location (optional)", text: $location)
                    .textFieldStyle(.plain)

                LabeledContent("Color") {
                    HStack(spacing: 8) {
                        ForEach(EventColor.allCases, id: \.self) { ec in
                            Button {
                                color = ec
                            } label: {
                                Circle()
                                    .fill(Color(hex: ec.hex))
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white.opacity(0.6), lineWidth: color == ec ? 2.5 : 0)
                                    )
                                    .shadow(color: color == ec ? Color(hex: ec.hex).opacity(0.5) : .clear, radius: 4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Cancel") { onSave() }
                    Button("Add Event") { save() }
                        .buttonStyle(.borderedProminent)
                        .disabled(title.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }

    private func save() {
        let event = STEvent(
            title: title,
            notes: notes,
            startDate: startDate,
            endDate: endDate,
            isAllDay: isAllDay,
            location: location,
            color: color
        )
        ctx.insert(event)
        NotificationManager.shared.scheduleEventReminder(for: event)
        onSave()
    }
}

// MARK: - FlowLayout (simple tag chip wrap)

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        var height: CGFloat = 0
        var x: CGFloat = 0
        var rowH: CGFloat = 0

        for view in subviews {
            let s = view.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 {
                height += rowH + spacing
                x = 0; rowH = 0
            }
            rowH = max(rowH, s.height)
            x += s.width + spacing
        }
        return CGSize(width: width, height: height + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowH: CGFloat = 0

        for view in subviews {
            let s = view.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX {
                y += rowH + spacing; x = bounds.minX; rowH = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            rowH = max(rowH, s.height)
            x += s.width + spacing
        }
    }
}
