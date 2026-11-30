import Foundation

/// Compact, privacy-reduced snapshot of today's state for Home/Lock Screen
/// widgets. Written by the app into the App Group container (if available).
public struct WidgetSnapshot: Codable, Hashable, Sendable {
    public struct Priority: Codable, Hashable, Sendable {
        public var text: String
        public var isDone: Bool
    }
    public var generatedAt: Date
    public var day: LocalDay
    public var mission: String
    public var priorities: [Priority]
    public var habitsDone: Int
    public var habitsTotal: Int
    public var bookTitle: String?
    public var bookProgress: Double?
    public var focusGoal: String?
    public var focusGoalProgress: Double?
    public var nextMilestone: String?
    public var nextMilestoneDay: LocalDay?

    public static let fileName = "widget-snapshot.json"

    public static var placeholder: WidgetSnapshot {
        WidgetSnapshot(generatedAt: Date(), day: .today(), mission: L("Heute konzentriere ich mich auf das Wesentliche.", "Today I focus on what matters.").text,
                       priorities: [Priority(text: "—", isDone: false)], habitsDone: 0, habitsTotal: 0,
                       bookTitle: nil, bookProgress: nil, focusGoal: nil, focusGoalProgress: nil, nextMilestone: nil, nextMilestoneDay: nil)
    }

    @MainActor
    public static func make(store: PothosStore) -> WidgetSnapshot {
        let today = store.today
        let plan = store.dailyPlan(for: today)
        let progress = HabitEngine.todayProgress(habits: store.activeHabits, today: today, logIndex: store.habitLogIndex,
                                                 pauses: store.pauses.items, firstWeekday: store.settings.firstWeekday)
        let book = store.currentlyReading.first
        let focus = GoalEngine.nextStrategicAction(goals: store.goals.items, weights: store.settings.priorityWeights, today: today)
            ?? store.goals.items.filter { $0.status.isOpen }.max { $0.priority < $1.priority }
        let milestone = GoalEngine.upcomingMilestones(store.milestones.items, goals: store.goals.items, today: today, days: 60).first
        return WidgetSnapshot(generatedAt: store.now(), day: today, mission: plan?.mission ?? "",
                              priorities: (plan?.priorities ?? []).map { Priority(text: $0.text, isDone: $0.isDone) },
                              habitsDone: progress.done, habitsTotal: progress.total,
                              bookTitle: book?.title, bookProgress: book.map(ReadingEngine.progress),
                              focusGoal: focus?.title, focusGoalProgress: focus.map { store.progress(of: $0) },
                              nextMilestone: milestone?.title, nextMilestoneDay: milestone?.targetDay)
    }
}
