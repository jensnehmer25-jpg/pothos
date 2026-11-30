import Foundation
import XCTest
@testable import PothosKit

enum TestEnv {
    static let berlin: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.locale = Locale(identifier: "de_DE")
        return c
    }()

    static func date(_ s: String, hour: Int = 10, minute: Int = 0, calendar: Calendar = berlin) -> Date {
        LocalDay(string: s)!.date(hour: hour, minute: minute, calendar: calendar)!
    }

    static func day(_ s: String) -> LocalDay { LocalDay(string: s)! }
}

/// Runs test code on the main actor (XCTest runs tests on the main thread).
func onMain<T>(_ body: @MainActor () throws -> T) rethrows -> T {
    try MainActor.assumeIsolated(body)
}

/// Mutable clock for tests.
final class TestClock: @unchecked Sendable {
    var now: Date
    init(_ now: Date) { self.now = now }
}

@MainActor
func makeStore(today: String = "2026-11-30", hour: Int = 10, backend: PersistenceBackend = InMemoryBackend(), clock: TestClock? = nil) throws -> (PothosStore, TestClock) {
    let clock = clock ?? TestClock(TestEnv.date(today, hour: hour))
    let store = try PothosStore(backend: backend, calendar: TestEnv.berlin, now: { clock.now })
    store.autoFlush = false
    return (store, clock)
}

func makeHabit(_ name: String = "Test", schedule: HabitSchedule = .daily, tracking: HabitTracking = .check,
               target: Double = 1, direction: HabitDirection = .build, start: String = "2026-11-01") -> Habit {
    var h = Habit()
    h.name = name
    h.schedule = schedule
    h.tracking = tracking
    h.target = target
    h.direction = direction
    h.startDay = TestEnv.day(start)
    return h
}

func logs(_ habit: Habit, _ entries: [String: Double]) -> [LocalDay: HabitLog] {
    var result: [LocalDay: HabitLog] = [:]
    for (d, v) in entries {
        var l = HabitLog()
        l.habitID = habit.id
        l.day = TestEnv.day(d)
        l.value = v
        result[l.day] = l
    }
    return result
}
