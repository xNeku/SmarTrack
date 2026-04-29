//
//  TasksView.swift
//  SmarTrack
//

import SwiftUI
import SwiftData

struct TasksView: View {

    @Environment(\.modelContext) private var ctx
    @Query(sort: \STTask.createdAt, order: .reverse) private var tasks: [STTask]
    @Environment(AppState.self) private var app

    @State private var filter: TaskFilter    = .all
    @State private var searchText: String    = ""
    @State private var selectedCategory: TaskCategory? = nil
    @State private var showCompleted: Bool   = false

    private var filtered: [STTask] {
        tasks.filter { task in
            // Search
            if !searchText.isEmpty {
                guard task.title.localizedCaseInsensitiveContains(searchText) else { return false }
            }
            // Category
            if let cat = selectedCategory, task.category != cat { return false }
            // Filter tab
            switch filter {
            case .all:      return showCompleted ? true : !task.isCompleted
            case .today:    return task.isDueToday && !task.isCompleted
            case .overdue:  return task.isOverdue
            case .completed: return task.isCompleted
            }
        }
        .sorted { a, b in
            if a.isCompleted != b.isCompleted { return !a.isCompleted }
            if a.priority != b.priority { return priorityWeight(a.priority) > priorityWeight(b.priority) }
            if let ad = a.dueDate, let bd = b.dueDate { return ad < bd }
            if a.dueDate != nil { return true }
            return a.createdAt > b.createdAt
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // ── Toolbar ────────────────────────────────────────────
            HStack(spacing: 12) {
                filterPicker
                Spacer()
                categoryFilter
                Spacer()
                Toggle("Completed", isOn: $showCompleted)
                    .toggleStyle(.checkbox)
                    .font(.subheadline)
                Button {
                    app.addItemType = .task
                    app.showAddItem = true
                } label: {
                    Label("New Task", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.bgCard)

            Divider()

            // ── Search ─────────────────────────────────────────────
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.txtSecondary)
                TextField("Search tasks…", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Color.txtSecondary)
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            Divider()

            // ── List ───────────────────────────────────────────────
            if filtered.isEmpty {
                STEmptyState(
                    symbol: "checkmark.circle",
                    title: "No tasks",
                    subtitle: "Add a task or adjust your filters."
                )
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(filtered) { task in
                        TaskRow(task: task)
                            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                    .onDelete(perform: deleteTasks)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.bgBase)
        .navigationTitle("Tasks")
    }

    // MARK: - Sub-views

    private var filterPicker: some View {
        Picker("Filter", selection: $filter) {
            ForEach(TaskFilter.allCases) { f in
                Text(f.label).tag(f)
            }
        }
        .pickerStyle(.segmented)
        .fixedSize()
    }

    private var categoryFilter: some View {
        Picker("Category", selection: $selectedCategory) {
            Text("All").tag(Optional<TaskCategory>.none)
            ForEach(TaskCategory.allCases, id: \.self) { cat in
                Label(cat.rawValue, systemImage: cat.symbol).tag(Optional(cat))
            }
        }
        .labelsHidden()
        .fixedSize()
    }

    private func deleteTasks(_ offsets: IndexSet) {
        withAnimation {
            offsets.map { filtered[$0] }.forEach { ctx.delete($0) }
        }
    }

    private func priorityWeight(_ p: TaskPriority) -> Int {
        switch p { case .urgent: return 3; case .high: return 2; case .medium: return 1; case .low: return 0 }
    }
}

// MARK: - Filter Enum

enum TaskFilter: String, CaseIterable, Identifiable {
    case all, today, overdue, completed
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all:       return "All"
        case .today:     return "Today"
        case .overdue:   return "Overdue"
        case .completed: return "Done"
        }
    }
}

// MARK: - TaskRow

struct TaskRow: View {
    @Bindable var task: STTask
    @State private var isExpanded = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                // Complete button
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        task.isCompleted ? task.markIncomplete() : task.markCompleted()
                    }
                } label: {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(task.isCompleted ? Color.sage : Color.txtTertiary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)

                // Content
                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.subheadline.weight(.medium))
                        .strikethrough(task.isCompleted, color: Color.txtSecondary)
                        .foregroundStyle(task.isCompleted ? Color.txtSecondary : Color.txtPrimary)

                    HStack(spacing: 6) {
                        if let due = task.dueDate {
                            Label(due.formatted(date: .omitted, time: .shortened), systemImage: "clock")
                                .labelStyle(.titleAndIcon)
                                .font(.caption)
                                .foregroundStyle(task.isOverdue ? Color.prioUrgent : Color.txtSecondary)
                        }
                        if !task.tags.isEmpty {
                            Text(task.tags.map { "#\($0)" }.joined(separator: " "))
                                .font(.caption)
                                .foregroundStyle(Color.txtTertiary)
                        }
                    }
                }

                Spacer()

                // Badges
                HStack(spacing: 6) {
                    PillBadge(label: task.priority.rawValue, color: task.priority.accentColor)
                    PillBadge(label: task.category.rawValue, color: task.category.accentColor)
                }

                // Expand toggle
                Button {
                    withAnimation(.spring(response: 0.3)) { isExpanded.toggle() }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .foregroundStyle(Color.txtTertiary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .buttonStyle(.plain)
                .opacity(task.notes.isEmpty ? 0 : 1)
            }
            .padding(.vertical, 12)

            // Expanded notes
            if isExpanded && !task.notes.isEmpty {
                Text(task.notes)
                    .font(.subheadline)
                    .foregroundStyle(Color.txtSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 10)
                    .padding(.leading, 32)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 12)
        .background(Color.bgCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.borderNormal, lineWidth: 1)
        )
        .padding(.vertical, 3)
    }
}
