import Foundation

public struct HabitSchedule: Codable, Hashable, Sendable {
    public var kind: ScheduleKind = .daily
    /// ISO weekdays (1 = Monday … 7 = Sunday) for `.specificDays`.
    public var weekdays: [Int] = []
    /// Required completions per period for `.timesPerWeek` / `.timesPerMonth`.
    public var times = 1

    public init(kind: ScheduleKind = .daily, weekdays: [Int] = [], times: Int = 1) {
        self.kind = kind
        self.weekdays = weekdays
        self.times = max(1, times)
    }

    public static let daily = HabitSchedule(kind: .daily)
    public static let weekdays = HabitSchedule(kind: .weekdays)
    public static func perWeek(_ n: Int) -> HabitSchedule { HabitSchedule(kind: .timesPerWeek, times: n) }
    public static func perMonth(_ n: Int) -> HabitSchedule { HabitSchedule(kind: .timesPerMonth, times: n) }

    public var summary: String {
        let lang = AppLanguage.current
        switch kind {
        case .daily: return L("Täglich", "Daily")(lang)
        case .weekdays: return L("Werktags", "Weekdays")(lang)
        case .specificDays:
            let names = lang == .de ? ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"] : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            return weekdays.sorted().compactMap { names[safe: $0 - 1] }.joined(separator: ", ")
        case .timesPerWeek:
            if times == 1 { return L("Wöchentlich", "Weekly")(lang) }
            return "\(times)× " + L("pro Woche", "per week")(lang)
        case .timesPerMonth:
            if times == 1 { return L("Monatlich", "Monthly")(lang) }
            return "\(times)× " + L("pro Monat", "per month")(lang)
        }
    }
}

/// A historical change of a habit's target or schedule.
public struct HabitTargetChange: Codable, Hashable, Sendable, Identifiable {
    public var id = UUID()
    /// First day the new target applies.
    public var day: LocalDay
    public var target: Double
    public var schedule: HabitSchedule

    public init(day: LocalDay, target: Double, schedule: HabitSchedule) {
        self.day = day
        self.target = target
        self.schedule = schedule
    }
}

public struct Habit: PothosEntity {
    public static let kind: EntityKind = .habit
    public var id = UUID()
    public var name = ""
    public var details = ""
    public var pillar: Pillar = .aurelius
    public var lifeAreaID: UUID?
    public var tracking: HabitTracking = .check
    public var direction: HabitDirection = .build
    /// Daily target value (1 for check habits).
    public var target: Double = 1
    public var unit = ""
    public var schedule = HabitSchedule.daily
    public var startDay = LocalDay.today()
    public var isArchived = false
    public var sortIndex = 0
    public var goalIDs: [UUID] = []
    public var traitIDs: [UUID] = []
    /// Key of the seed template (e.g. "morningCheckIn") – enables automations.
    public var templateKey: String?
    public var targetHistory: [HabitTargetChange] = []
    public var reminder: NotificationSetting?
    public var createdAt = Date()
    public var updatedAt = Date()
    public init() {}

    public var isCheck: Bool { tracking == .check }

    public var unitLabel: String {
        unit.isBlank ? tracking.defaultUnit.text : unit
    }

    /// Target that applied on `day` (history aware).
    public func target(on day: LocalDay) -> Double {
        effectiveChange(on: day)?.target ?? target
    }

    /// Schedule that applied on `day` (history aware).
    public func schedule(on day: LocalDay) -> HabitSchedule {
        effectiveChange(on: day)?.schedule ?? schedule
    }

    private func effectiveChange(on day: LocalDay) -> HabitTargetChange? {
        guard !targetHistory.isEmpty else { return nil }
        let sorted = targetHistory.sorted { $0.day < $1.day }
        if let match = sorted.last(where: { $0.day <= day }) { return match }
        return sorted.first
    }

    /// Short target description, e.g. "30 Min." or "max. 60 Min.".
    public var targetSummary: String {
        if tracking == .check { return schedule.summary }
        let value = NumberText.format(target)
        let prefix = direction == .reduce ? L("max. ", "max ")(AppLanguage.current) : ""
        return "\(prefix)\(value) \(unitLabel)".trimmed + " · " + schedule.summary
    }
}

public struct HabitLog: PothosEntity {
    public static let kind: EntityKind = .habitLog
    public var id = UUID()
    public var habitID = UUID()
    public var day = LocalDay.today()
    public var value: Double = 1
    public var state: HabitLogState = .recorded
    public var note = ""
    public var loggedAt = Date()
    public init() {}
}

/// Planned break (vacation, illness, recovery). Days inside a pause are
/// excused and never count against statistics.
public struct PausePeriod: PothosEntity {
    public static let kind: EntityKind = .pausePeriod
    public var id = UUID()
    public var startDay = LocalDay.today()
    public var endDay = LocalDay.today()
    public var reason: PauseReason = .recovery
    /// Affected habits – empty means all habits.
    public var habitIDs: [UUID] = []
    public var note = ""
    public init() {}

    public var range: DayRange { DayRange(start: startDay, end: endDay) }

    public func applies(to habitID: UUID, on day: LocalDay) -> Bool {
        range.contains(day) && (habitIDs.isEmpty || habitIDs.contains(habitID))
    }
}
