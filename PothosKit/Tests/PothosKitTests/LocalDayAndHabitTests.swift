import Foundation
import XCTest
@testable import PothosKit

final class LocalDayTests: XCTestCase {

    func testParsingAndFormatting() {
        XCTAssertEqual(LocalDay(string: "2026-11-30")?.string, "2026-11-30")
        XCTAssertNil(LocalDay(string: "2026-02-30"))
        XCTAssertNil(LocalDay(string: "2026-13-01"))
        XCTAssertNil(LocalDay(string: "garbage"))
        XCTAssertEqual(LocalDay(year: 2026, month: 1, day: 5).string, "2026-01-05")
    }

    func testCodableAsString() throws {
        let data = try JSONEncoder().encode([TestEnv.day("2026-03-29")])
        XCTAssertEqual(String(data: data, encoding: .utf8), "[\"2026-03-29\"]")
        XCTAssertEqual(try JSONDecoder().decode([LocalDay].self, from: data), [TestEnv.day("2026-03-29")])
        XCTAssertThrowsError(try JSONDecoder().decode([LocalDay].self, from: Data("[\"2026-02-31\"]".utf8)))
    }

    func testJulianRoundTripAndWeekday() {
        var day = TestEnv.day("1999-12-25")
        for _ in 0..<3000 {
            XCTAssertEqual(LocalDay(julianDay: day.julianDay), day)
            day = day.adding(days: 7)
        }
        XCTAssertEqual(TestEnv.day("2026-11-30").isoWeekday, 1) // Monday
        XCTAssertEqual(TestEnv.day("2026-11-29").isoWeekday, 7) // Sunday
        XCTAssertEqual(TestEnv.day("2000-01-01").isoWeekday, 6) // Saturday
    }

    func testMonthAndYearBoundaries() {
        XCTAssertEqual(TestEnv.day("2026-12-31").adding(days: 1), TestEnv.day("2027-01-01"))
        XCTAssertEqual(TestEnv.day("2028-02-28").adding(days: 1), TestEnv.day("2028-02-29"))
        XCTAssertEqual(TestEnv.day("2027-02-28").adding(days: 1), TestEnv.day("2027-03-01"))
        XCTAssertEqual(TestEnv.day("2026-01-31").adding(months: 1), TestEnv.day("2026-02-28"))
        XCTAssertEqual(TestEnv.day("2026-11-15").adding(months: -12), TestEnv.day("2025-11-15"))
        XCTAssertEqual(TestEnv.day("2026-01-15").adding(months: -1), TestEnv.day("2025-12-15"))
        XCTAssertEqual(TestEnv.day("2028-02-29").adding(years: 1), TestEnv.day("2029-02-28"))
        XCTAssertEqual(TestEnv.day("2026-11-30").endOfMonth, TestEnv.day("2026-11-30"))
        XCTAssertEqual(TestEnv.day("2026-11-30").endOfQuarter, TestEnv.day("2026-12-31"))
        XCTAssertEqual(TestEnv.day("2026-05-10").startOfQuarter, TestEnv.day("2026-04-01"))
        XCTAssertEqual(TestEnv.day("2026-12-31").days(until: TestEnv.day("2027-01-02")), 2)
    }

    func testISOWeeks() {
        XCTAssertEqual(TestEnv.day("2026-01-01").isoWeek.week, 1)
        XCTAssertEqual(TestEnv.day("2027-01-01").isoWeek.week, 53)
        XCTAssertEqual(TestEnv.day("2027-01-01").isoWeek.year, 2026)
        XCTAssertEqual(TestEnv.day("2026-11-30").startOfWeek(), TestEnv.day("2026-11-30"))
        XCTAssertEqual(TestEnv.day("2026-12-06").startOfWeek(), TestEnv.day("2026-11-30"))
        XCTAssertEqual(TestEnv.day("2026-12-05").startOfWeek(firstWeekday: 7), TestEnv.day("2026-11-29"))
    }

    func testDaylightSavingTransitions() {
        let cal = TestEnv.berlin
        // Spring forward: 2026-03-29 has 23 hours in Berlin.
        let spring = TestEnv.day("2026-03-29")
        let length = spring.adding(days: 1).startDate(in: cal).timeIntervalSince(spring.startDate(in: cal))
        XCTAssertEqual(length, 23 * 3600)
        // Late evening stays on the same local day on both DST dates.
        XCTAssertEqual(LocalDay(TestEnv.date("2026-03-29", hour: 23, minute: 30), calendar: cal), spring)
        XCTAssertEqual(LocalDay(TestEnv.date("2026-10-25", hour: 23, minute: 59), calendar: cal), TestEnv.day("2026-10-25"))
        // Autumn: 25 hours.
        let autumn = TestEnv.day("2026-10-25")
        XCTAssertEqual(autumn.adding(days: 1).startDate(in: cal).timeIntervalSince(autumn.startDate(in: cal)), 25 * 3600)
        // Day arithmetic is unaffected by DST.
        XCTAssertEqual(TestEnv.day("2026-03-28").adding(days: 2), TestEnv.day("2026-03-30"))
    }

    func testTimeZoneChangeKeepsStoredDays() {
        var ny = Calendar(identifier: .gregorian)
        ny.timeZone = TimeZone(identifier: "America/New_York")!
        let instant = TestEnv.date("2026-11-30", hour: 2) // 02:00 Berlin = 20:00 previous day in New York
        XCTAssertEqual(LocalDay(instant, calendar: TestEnv.berlin), TestEnv.day("2026-11-30"))
        XCTAssertEqual(LocalDay(instant, calendar: ny), TestEnv.day("2026-11-29"))
    }

    func testDayRanges() {
        let r = DayRange(start: TestEnv.day("2026-11-25"), end: TestEnv.day("2026-12-03"))
        XCTAssertEqual(r.count, 9)
        XCTAssertEqual(r.weeks().count, 2)
        XCTAssertEqual(r.months().count, 2)
        XCTAssertEqual(DayRange.last(30, endingOn: TestEnv.day("2026-11-30")).start, TestEnv.day("2026-11-01"))
        XCTAssertEqual(DayRange(start: TestEnv.day("2026-12-01"), end: TestEnv.day("2026-11-01")).start, TestEnv.day("2026-11-01"))
    }

    func testTextSearchAndNumbers() {
        XCTAssertTrue(TextSearch.matches("arger stra", ["Ärger", "Straße"]))
        XCTAssertFalse(TextSearch.matches("xyz", ["abc"]))
        XCTAssertEqual(NumberText.parse("1.234,5"), 1234.5)
        XCTAssertEqual(NumberText.parse("2,5"), 2.5)
        XCTAssertEqual(NumberText.parse("3.75"), 3.75)
        XCTAssertNil(NumberText.parse(""))
    }
}

final class HabitEngineTests: XCTestCase {
    let today = TestEnv.day("2026-11-30") // Monday

    func testDailyStreaksIgnorePendingToday() {
        let h = makeHabit()
        let l = logs(h, ["2026-11-27": 1, "2026-11-28": 1, "2026-11-29": 1])
        let s = HabitEngine.streaks(h, today: today, logs: l, pauses: [])
        XCTAssertEqual(s.current, 3)
        XCTAssertEqual(HabitEngine.status(h, on: today, today: today, logs: l, pauses: []), .pending)
        XCTAssertEqual(HabitEngine.status(h, on: TestEnv.day("2026-11-26"), today: today, logs: l, pauses: []), .missed)
    }

    func testWeekdaysScheduleSkipsWeekend() {
        let h = makeHabit(schedule: .weekdays)
        let l = logs(h, ["2026-11-26": 1, "2026-11-27": 1])
        XCTAssertEqual(HabitEngine.status(h, on: TestEnv.day("2026-11-28"), today: today, logs: l, pauses: []), .notDue)
        XCTAssertEqual(HabitEngine.streaks(h, today: today, logs: l, pauses: []).current, 2)
    }

    func testPausedDaysDoNotCountAgainst() {
        let h = makeHabit(start: "2026-11-20")
        var pause = PausePeriod()
        pause.startDay = TestEnv.day("2026-11-24")
        pause.endDay = TestEnv.day("2026-11-27")
        let l = logs(h, ["2026-11-20": 1, "2026-11-21": 1, "2026-11-22": 1, "2026-11-23": 1, "2026-11-28": 1, "2026-11-29": 1])
        let stats = HabitEngine.stats(h, range: DayRange(start: TestEnv.day("2026-11-20"), end: today), today: today, logs: l, pauses: [pause])
        XCTAssertEqual(stats.due, 6)
        XCTAssertEqual(stats.completed, 6)
        XCTAssertEqual(stats.paused, 4)
        XCTAssertEqual(stats.rate, 1)
        XCTAssertEqual(stats.currentStreak, 6)
    }

    func testSkippedIsNeutral() {
        let h = makeHabit(start: "2026-11-27")
        var l = logs(h, ["2026-11-27": 1, "2026-11-29": 1])
        var skip = HabitLog()
        skip.habitID = h.id
        skip.day = TestEnv.day("2026-11-28")
        skip.state = .skipped
        skip.value = 0
        l[skip.day] = skip
        let stats = HabitEngine.stats(h, range: DayRange(start: TestEnv.day("2026-11-27"), end: today), today: today, logs: l, pauses: [])
        XCTAssertEqual(stats.due, 2)
        XCTAssertEqual(stats.skipped, 1)
        XCTAssertEqual(stats.currentStreak, 2)
    }

    func testTimesPerWeek() {
        let h = makeHabit(schedule: .perWeek(3), start: "2026-11-09")
        // Week 46 (Nov 9–15): 3 done; week 47 (16–22): 2 done; week 48 (23–29): 3 done; week 49 running.
        let l = logs(h, ["2026-11-09": 1, "2026-11-11": 1, "2026-11-13": 1,
                         "2026-11-17": 1, "2026-11-19": 1,
                         "2026-11-23": 1, "2026-11-25": 1, "2026-11-27": 1,
                         "2026-11-30": 1])
        let stats = HabitEngine.stats(h, range: DayRange(start: TestEnv.day("2026-11-09"), end: today), today: today, logs: l, pauses: [])
        XCTAssertEqual(stats.unit, .week)
        XCTAssertEqual(stats.due, 3)       // running week not counted
        XCTAssertEqual(stats.completed, 2)
        XCTAssertEqual(stats.currentStreak, 1)
        XCTAssertEqual(stats.longestStreak, 1)
        XCTAssertEqual(HabitEngine.periodProgress(h, containing: today, logs: l, pauses: []).done, 1)
        // Once the quota is met, remaining days are not due.
        XCTAssertEqual(HabitEngine.status(h, on: TestEnv.day("2026-11-28"), today: today, logs: l, pauses: []), .notDue)
    }

    func testWeeklyQuotaReducedByPause() {
        let h = makeHabit(schedule: .perWeek(3), start: "2026-11-01")
        var pause = PausePeriod()
        pause.startDay = TestEnv.day("2026-11-23")
        pause.endDay = TestEnv.day("2026-11-26") // 4 of 7 days paused
        let week = DayRange.week(containing: TestEnv.day("2026-11-25"))
        XCTAssertEqual(HabitEngine.quota(h, period: week, pauses: [pause]), 2)
        pause.endDay = TestEnv.day("2026-11-29")
        XCTAssertEqual(HabitEngine.quota(h, period: week, pauses: [pause]), 0)
    }

    func testMonthlyFrequencyAcrossYearBoundary() {
        let h = makeHabit(schedule: .perMonth(1), start: "2026-10-01")
        let l = logs(h, ["2026-10-15": 1, "2026-11-03": 1, "2026-12-30": 1])
        let jan = TestEnv.day("2027-01-10")
        let stats = HabitEngine.stats(h, range: DayRange(start: TestEnv.day("2026-10-01"), end: jan), today: jan, logs: l, pauses: [])
        XCTAssertEqual(stats.unit, .month)
        XCTAssertEqual(stats.due, 3)
        XCTAssertEqual(stats.completed, 3)
        XCTAssertEqual(stats.currentStreak, 3)
    }

    func testReduceHabit() {
        let h = makeHabit(tracking: .duration, target: 60, direction: .reduce)
        let l = logs(h, ["2026-11-28": 45, "2026-11-29": 90])
        XCTAssertTrue(HabitEngine.isCompleted(h, log: l[TestEnv.day("2026-11-28")]))
        XCTAssertFalse(HabitEngine.isCompleted(h, log: l[TestEnv.day("2026-11-29")]))
    }

    func testQuantityHabitPartial() {
        let h = makeHabit(tracking: .duration, target: 30, start: "2026-11-29")
        let l = logs(h, ["2026-11-30": 15])
        XCTAssertEqual(HabitEngine.status(h, on: today, today: today, logs: l, pauses: []), .partial(0.5))
    }

    func testTargetHistoryEvaluatesPastWithOldTarget() {
        var h = makeHabit(tracking: .duration, target: 60, start: "2026-11-01")
        h.targetHistory = [HabitTargetChange(day: TestEnv.day("2026-11-01"), target: 30, schedule: .daily),
                           HabitTargetChange(day: TestEnv.day("2026-11-20"), target: 60, schedule: .daily)]
        let l = logs(h, ["2026-11-10": 30, "2026-11-25": 30])
        XCTAssertTrue(HabitEngine.isCompleted(h, log: l[TestEnv.day("2026-11-10")]))
        XCTAssertFalse(HabitEngine.isCompleted(h, log: l[TestEnv.day("2026-11-25")]))
    }

    func testBeforeStartNotCounted() {
        let h = makeHabit(start: "2026-11-29")
        let stats = HabitEngine.stats(h, range: DayRange.last(30, endingOn: today), today: today, logs: [:], pauses: [])
        XCTAssertEqual(stats.due, 1) // only 29 Nov; today is pending
        XCTAssertEqual(stats.missed, 1)
    }

    func testNoDataYieldsNilRate() {
        let h = makeHabit(start: "2026-11-30")
        let stats = HabitEngine.stats(h, range: DayRange.last(7, endingOn: today), today: today, logs: [:], pauses: [])
        XCTAssertNil(stats.rate)
    }
}
