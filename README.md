<div align="center">

# SmarTrack

**A personal productivity app for macOS, built from scratch with SwiftUI and SwiftData.**

![Swift](https://img.shields.io/badge/Swift-5.9-orange?logo=swift)
![Platform](https://img.shields.io/badge/Platform-macOS%2014%2B-blue?logo=apple)
![Xcode](https://img.shields.io/badge/Xcode-15%2B-147EFB?logo=xcode)
![SwiftData](https://img.shields.io/badge/SwiftData-✓-green)
![WidgetKit](https://img.shields.io/badge/WidgetKit-✓-purple)

</div>

---

## What is SmarTrack?

SmarTrack is a native macOS productivity tracker I designed and built to manage my daily tasks, study routines, exam countdowns, and personal challenges — all in one place. It's not a tutorial project; it's a real app I use every day.

The goal was to build something minimal but powerful, with a custom dark aesthetic, fluid animations, and integrations that actually save time.

---

## Features

### Task Management
- Create tasks with priority levels, categories, due dates and tags
- Filter by status (All / Today / Overdue / Done), category and free text search
- Inline completion with animated checkmark and strikethrough

### Routine Tracker
- Three scheduling modes: **Fixed** (exact time + notification), **Flexible** (anytime), **Variable** (different time per weekday)
- Streak counter and total completions per routine
- Active/inactive toggle per routine

### Habit Challenges
- Dedicated challenge system for quitting or reducing habits (smoking, alcohol, junk food, exercise, custom)
- Daily count logging with a quick-tap number pad
- 7-day bar chart showing progress per challenge
- Win/lose logic with streak tracking

### Exam Countdown
- Tasks categorised as Exam appear in a dashboard banner with days remaining
- Urgent priority styling as exam date approaches

### Calendar & Weekly Schedule
- Monthly calendar view with dot indicators for days with content
- **Week view**: a full hourly grid (6am–11pm) across 7 columns showing events as time-blocks and tasks as priority-coloured pills
- Navigate between weeks, with a red "current time" indicator line

### Obsidian Integration
- Watches a `.md` file in any Obsidian vault and auto-syncs tasks, events and routines on every save
- Supports the app's custom markdown format with due dates, priorities, categories and tags
- No plugin needed — plain markdown, edited anywhere (including from Claude)

### Notifications
- Morning and evening day-review popups (configurable hours)
- Task reminders 15 min before due time
- Routine reminders for fixed-schedule routines
- Event reminders 15 min before start

### macOS Widget
- Small widget: pending task count + routine progress + next event
- Medium widget: task list with priority colour dots + stats panel
- Updates via App Groups shared UserDefaults + WidgetKit timeline reload

---

## Tech Stack

| Area | Technology |
|---|---|
| UI | SwiftUI (NavigationSplitView, custom layouts) |
| Persistence | SwiftData (`@Model`, `@Query`, `#Predicate`) |
| State | `@Observable` (AppState), `@Bindable` |
| Notifications | UserNotifications framework |
| File watching | Security-scoped bookmarks + URL polling |
| Widget | WidgetKit + App Groups (shared UserDefaults) |
| Architecture | Single-target macOS app + Widget Extension |

---

## Architecture Highlights

- **No third-party dependencies** — 100% Apple frameworks
- Custom `FlowLayout` (SwiftUI `Layout` protocol) for tag chips
- Security-scoped bookmark persistence for cross-session Obsidian vault access
- SwiftData schema migration handling with automatic store recovery
- `SchedulingMode` enum drives variable-time routines with JSON-encoded weekday→time maps
- Shared `WidgetData` Codable struct bridges the main app and widget extension via App Groups

---

## Screenshots

> *Coming soon — running on macOS Sequoia*

---

## Setup

1. Clone the repo
2. Open `SmarTrack.xcodeproj` in Xcode 15+
3. Select your personal team in **Signing & Capabilities**
4. Add `perezoso1.png` and `perezoso2.png` to `Assets.xcassets` (the mascot images are not included in the repo)
5. Build and run the `SmarTrack` scheme

---

## Obsidian Sync Format

Create a `SmarTrack.md` file in your vault and point the app to it from Settings:

```markdown
## Tasks
- [ ] Study for exam @due(2026-05-15) #priority(urgent) #category(exam)
- [ ] Buy groceries @due(2026-05-01) #priority(low) #category(personal)

## Events
- Team meeting | 2026-05-10 10:00 | 2026-05-10 11:00 | Zoom
- Dentist       | 2026-05-12 09:00 | 2026-05-12 09:30

## Routines
- Morning run    | daily    | 07:00
- Gym            | weekdays
- Weekly review  | weekly   | 18:00
```

The app syncs on every save — no manual refresh needed.

---

## About

Built by **@xNeku** — CS student, building things to learn how they actually work.

