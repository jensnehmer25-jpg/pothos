import Foundation

/// Status of a habit on a given day.
public enum HabitDayStatus: Equatable, Sendable {
    /// Not scheduled (or weekly/monthly quota already met).
    case notDue
    /// Before the habit's start day.
    case beforeStart
    /// Covered by a planned pause (vacation, illness, recovery).
    case paused
    /// Consciously skipped – neutral.
    case skipped
    /// Target reached.
    case completed
    /// Some progress, target not reached yet (fraction 0…1).
    case partial(Double)
    /// Due today and not done yet (no judgement during the day).
    case pending
    /// Due on a past day and not completed.
    case missed

    /// Whether this status counts in the denominator of completion rates.
    public var countsAsDue: Bool {
        switch self {
        case .completed, .partial, .missed: return true
        default: return false
        }
    }
}

public struct HabitStats: Equatable, Sendable {
    /// Unit of `currentStreak` / `longestStreak` (day, week or month).
    public enum StreakUnit: String, Sendable { case day, week, month }
    public var unit: StreakUnit = .day
    public var currentStreak = 0
    public var longestStreak = 0
    /// Number of due periods (days/weeks/months) in the range.
    public var due = 0
    public var completed = 0
    public var missed = 0
    public var skipped = 0
    public var paused = 0
    /// completed / due (nil if nothing was due).
    public var rate: Double?
    /// Average recorded value on days with a value.
    public var averageValue: Double?
    public var totalValue: Double = 0
    public init() {}
}

/// Pure habit logic: due dates, completion, streaks and statistics.
///
/// Rules (documented in ARCHITECTURE.md):
/// * Only *due* periods count. Not-scheduled days, days before the start,
///   paused days and consciously skipped days never count as failures.
/// * The current day / week / month is never counted as missed while it is
///   still running.
/// * Weekly / monthly frequencies are evaluated per period; a paused part of a
///   period reduces the quota proportionally.
public enum HabitEngine {

    public static func isCompleted(_ habit: Habit, log: HabitLog?, on day: LocalDay? = nil) -> Bool {
        guard let log, log.state == .recorded else { return false }
        let target = habit.target(on: day ?? log.day)
        switch habit.direction {
        case .build: return log.value >= max(target, habit.isCheck ? 1 : 0.000_001) || (habit.isCheck && log.value > 0)
        case .reduce: return log.value <= target
        }
    }

    public static func fraction(_ habit: Habit, log: HabitLog?) -> Double {
        guard let log, log.state == .recorded else { return 0 }
        if isCompleted(habit, log: log) { return 1 }
        let target = habit.target(on: log.day)
        guard habit.direction == .build, target > 0 else { return 0 }
        return (log.value / target).clamped(0, 1)
    }

    public static func isPaused(_ habit: Habit, on day: LocalDay, pauses: [PausePeriod]) -> Bool {
        pauses.contains { $0.applies(to: habit.id, on: day) }
    }

    /// For day-based schedules: is the habit scheduled on `day`?
    public static func isScheduled(_ habit: Habit, on day: LocalDay) -> Bool {
        let schedule = habit.schedule(on: day)
        switch schedule.kind {
        case .daily: return true
        case .weekdays: return day.isoWeekday <= 5
        case .specificDays: return schedule.weekdays.contains(day.isoWeekday)
        case .timesPerWeek, .timesPerMonth: return true
        }
    }

    /// The period (week or month) a day belongs to for frequency habits.
    public static func period(of habit: Habit, containing day: LocalDay, firstWeekday: Int = 1) -> DayRange {
        switch habit.schedule(on: day).kind {
        case .timesPerMonth: return .month(containing: day)
        case .timesPerWeek: return .week(containing: day, firstWeekday: firstWeekday)
        default: return DayRange(start: day, end: day)
        }
    }

    /// Required completions in a period, reduced proportionally by paused days.
    public static func quota(_ habit: Habit, period: DayRange, pauses: [PausePeriod]) -> Int {
        let schedule = habit.schedule(on: period.start)
        let activeDays = period.days.filter { $0 >= habit.startDay && !isPaused(habit, on: $0, pauses: pauses) }.count
        guard activeDays > 0 else { return 0 }
        let full = Double(schedule.times)
        let ratio = Double(activeDays) / Double(period.count)
        return min(schedule.times, Int((full * ratio).rounded(.up)))
    }

    public static func completions(_ habit: Habit, in period: DayRange, logs: [LocalDay: HabitLog]) -> Int {
        period.days.filter { isCompleted(habit, log: logs[$0]) }.count
    }

    public static func status(_ habit: Habit, on day: LocalDay, today: LocalDay,
                              logs: [LocalDay: HabitLog], pauses: [PausePeriod], firstWeekday: Int = 1) -> HabitDayStatus {
        if day < habit.startDay { return .beforeStart }
        let log = logs[day]
        if log?.state == .skipped { return .skipped }
        if isCompleted(habit, log: log) { return .completed }
        if isPaused(habit, on: day, pauses: pauses) { return .paused }
        let schedule = habit.schedule(on: day)
        if schedule.kind.isDayBased {
            guard isScheduled(habit, on: day) else { return .notDue }
            if day > today { return .pending }
            let f = fraction(habit, log: log)
            if habit.direction == .build, f > 0 { return day == today ? .partial(f) : .missed }
            return day == today ? .pending : .missed
        }
        // Frequency habits: a single day is never "missed"; the period is evaluated.
        let period = period(of: habit, containing: day, firstWeekday: firstWeekday)
        let done = completions(habit, in: period, logs: logs)
        if done >= quota(habit, period: period, pauses: pauses) { return .notDue }
        if day > today { return .pending }
        let f = fraction(habit, log: log)
        if f > 0 { return .partial(f) }
        return .pending
    }

    /// Whether the habit should be shown as an open item today.
    public static func isOpenToday(_ habit: Habit, today: LocalDay, logs: [LocalDay: HabitLog], pauses: [PausePeriod], firstWeekday: Int = 1) -> Bool {
        switch status(habit, on: today, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday) {
        case .pending, .partial: return true
        default: return false
        }
    }

    /// Whether the habit appears in today's list at all (open or done today).
    public static func isRelevantToday(_ habit: Habit, today: LocalDay, logs: [LocalDay: HabitLog], pauses: [PausePeriod], firstWeekday: Int = 1) -> Bool {
        if habit.isArchived || today < habit.startDay { return false }
        if logs[today] != nil { return true }
        if isPaused(habit, on: today, pauses: pauses) { return false }
        return isOpenToday(habit, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday)
    }

    /// Progress text for frequency habits, e.g. (2, 3) for "2 of 3 this week".
    public static func periodProgress(_ habit: Habit, containing day: LocalDay, logs: [LocalDay: HabitLog],
                                      pauses: [PausePeriod], firstWeekday: Int = 1) -> (done: Int, quota: Int) {
        let period = period(of: habit, containing: day, firstWeekday: firstWeekday)
        return (completions(habit, in: period, logs: logs), quota(habit, period: period, pauses: pauses))
    }

    // MARK: Evaluation units

    private enum Outcome { case completed, missed, neutral, running }

    /// Evaluates each unit (day, week or month) in `range`, oldest first.
    private static func outcomes(_ habit: Habit, range: DayRange, today: LocalDay, logs: [LocalDay: HabitLog],
                                 pauses: [PausePeriod], firstWeekday: Int) -> [(DayRange, Outcome, HabitDayStatus?)] {
        var result: [(DayRange, Outcome, HabitDayStatus?)] = []
        var cursor = range.start
        while cursor <= range.end {
            let schedule = habit.schedule(on: cursor)
            if schedule.kind.isDayBased {
                let s = status(habit, on: cursor, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday)
                let outcome: Outcome
                switch s {
                case .completed: outcome = .completed
                case .missed: outcome = .missed
                case .pending, .partial: outcome = cursor >= today ? .running : .missed
                default: outcome = .neutral
                }
                result.append((DayRange(start: cursor, end: cursor), outcome, s))
                cursor = cursor.adding(days: 1)
            } else {
                let full = period(of: habit, containing: cursor, firstWeekday: firstWeekday)
                let q = quota(habit, period: full, pauses: pauses)
                let done = completions(habit, in: full, logs: logs)
                let outcome: Outcome
                if full.end < habit.startDay || q == 0 { outcome = .neutral }
                else if done >= q { outcome = .completed }
                else if full.end >= today { outcome = .running }
                else { outcome = .missed }
                result.append((full, outcome, nil))
                cursor = full.end.adding(days: 1)
            }
        }
        return result
    }

    public static func stats(_ habit: Habit, range: DayRange, today: LocalDay, logs: [LocalDay: HabitLog],
                             pauses: [PausePeriod], firstWeekday: Int = 1) -> HabitStats {
        var stats = HabitStats()
        let kind = habit.schedule.kind
        stats.unit = kind == .timesPerWeek ? .week : (kind == .timesPerMonth ? .month : .day)

        let clamped = DayRange(start: range.start, end: min(range.end, today))
        if range.start <= today {
            for (unit, outcome, dayStatus) in outcomes(habit, range: clamped, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday) {
                switch outcome {
                case .completed: stats.due += 1; stats.completed += 1
                case .missed: stats.due += 1; stats.missed += 1
                case .running, .neutral: break
                }
                if dayStatus == .paused { stats.paused += 1 }
                if dayStatus == .skipped { stats.skipped += 1 }
                _ = unit
            }
        }
        stats.rate = stats.due > 0 ? Double(stats.completed) / Double(stats.due) : nil

        let values = clamped.days.compactMap { logs[$0] }.filter { $0.state == .recorded }.map(\.value)
        stats.totalValue = values.reduce(0, +)
        stats.averageValue = values.isEmpty ? nil : stats.totalValue / Double(values.count)

        let streaks = streaks(habit, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday)
        stats.currentStreak = streaks.current
        stats.longestStreak = streaks.longest
        return stats
    }

    /// Current and longest streak. Neutral units (not due, paused, skipped)
    /// neither break nor extend a streak; a running period does not break it.
    public static func streaks(_ habit: Habit, today: LocalDay, logs: [LocalDay: HabitLog],
                               pauses: [PausePeriod], firstWeekday: Int = 1) -> (current: Int, longest: Int) {
        let earliestLog = logs.keys.min() ?? habit.startDay
        let start = min(habit.startDay, earliestLog)
        guard start <= today else { return (0, 0) }
        let units = outcomes(habit, range: DayRange(start: start, end: today), today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday)
        var longest = 0
        var run = 0
        for (_, outcome, _) in units {
            switch outcome {
            case .completed:
                run += 1
                longest = max(longest, run)
            case .missed:
                run = 0
            case .neutral, .running:
                break
            }
        }
        return (run, longest)
    }

    /// Completion intensity per day for the heatmap (0…1, nil = not due / neutral).
    public static func heatmap(_ habit: Habit, range: DayRange, today: LocalDay, logs: [LocalDay: HabitLog],
                               pauses: [PausePeriod], firstWeekday: Int = 1) -> [LocalDay: HabitDayStatus] {
        var result: [LocalDay: HabitDayStatus] = [:]
        for day in range where day <= today {
            result[day] = status(habit, on: day, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday)
        }
        return result
    }

    /// Aggregate completion rate of several habits (due periods only).
    public static func overallRate(habits: [Habit], range: DayRange, today: LocalDay,
                                   logIndex: [UUID: [LocalDay: HabitLog]], pauses: [PausePeriod], firstWeekday: Int = 1) -> (rate: Double?, due: Int, completed: Int) {
        var due = 0
        var completed = 0
        for habit in habits {
            let s = stats(habit, range: range, today: today, logs: logIndex[habit.id] ?? [:], pauses: pauses, firstWeekday: firstWeekday)
            due += s.due
            completed += s.completed
        }
        return (due > 0 ? Double(completed) / Double(due) : nil, due, completed)
    }

    /// Today's progress across habits relevant today: (done, total).
    public static func todayProgress(habits: [Habit], today: LocalDay, logIndex: [UUID: [LocalDay: HabitLog]],
                                     pauses: [PausePeriod], firstWeekday: Int = 1) -> (done: Int, total: Int) {
        var done = 0
        var total = 0
        for habit in habits where isRelevantToday(habit, today: today, logs: logIndex[habit.id] ?? [:], pauses: pauses, firstWeekday: firstWeekday) {
            let logs = logIndex[habit.id] ?? [:]
            let s = status(habit, on: today, today: today, logs: logs, pauses: pauses, firstWeekday: firstWeekday)
            if s == .skipped { continue }
            total += 1
            if s == .completed || isCompleted(habit, log: logs[today]) { done += 1 }
        }
        return (done, total)
    }
}
