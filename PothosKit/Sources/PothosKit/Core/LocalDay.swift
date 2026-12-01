import Foundation

/// A calendar day in the user's local calendar, independent of time zones.
///
/// PÓTHOS stores "days" (habit logs, check-ins, reading sessions …) as
/// `LocalDay` values instead of timestamps. A habit checked on 30 Nov in Berlin
/// stays on 30 Nov after travelling to New York or after a DST switch.
/// Day arithmetic uses the Julian Day Number and is therefore exact and
/// independent of DST transitions.
public struct LocalDay: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        // Normalise invalid input (e.g. 31 Feb) through the JDN round trip.
        let jdn = LocalDay.julianDayNumber(year: year, month: month, day: 1) + (day - 1)
        let normalized = LocalDay.fromJulian(jdn)
        if month >= 1 && month <= 12 {
            self.year = normalized.year
            self.month = normalized.month
            self.day = normalized.day
        } else {
            self.year = year
            self.month = min(max(month, 1), 12)
            self.day = max(day, 1)
        }
    }

    private init(raw year: Int, _ month: Int, _ day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The local day a given instant falls on in `calendar` (with its time zone).
    public init(_ date: Date, calendar: Calendar = .current) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(raw: c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }

    /// Parses `yyyy-MM-dd`.
    public init?(string: String) {
        let parts = string.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        let candidate = LocalDay(year: y, month: m, day: d)
        guard candidate.month == m, candidate.day == d else { return nil }
        self = candidate
    }

    public static func today(calendar: Calendar = .current, now: Date = Date()) -> LocalDay {
        LocalDay(now, calendar: calendar)
    }

    // MARK: Codable as "yyyy-MM-dd"

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        guard let day = LocalDay(string: value) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid LocalDay '\(value)'")
        }
        self = day
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(string)
    }

    // MARK: Representation

    public var string: String {
        "\(LocalDay.pad(year, 4))-\(LocalDay.pad(month, 2))-\(LocalDay.pad(day, 2))"
    }

    /// Zero-padded number, e.g. pad(7, 2) == "07".
    public static func pad(_ value: Int, _ width: Int) -> String {
        let s = String(abs(value))
        let padded = s.count >= width ? s : String(repeating: "0", count: width - s.count) + s
        return value < 0 ? "-" + padded : padded
    }

    /// "2026-11" – used for stable identifiers.
    public var monthKey: String { "\(LocalDay.pad(year, 4))-\(LocalDay.pad(month, 2))" }

    public var description: String { string }

    public static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    // MARK: Julian Day Number

    static func julianDayNumber(year: Int, month: Int, day: Int) -> Int {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    static func fromJulian(_ jdn: Int) -> LocalDay {
        let a = jdn + 32044
        let b = (4 * a + 3) / 146097
        let c = a - 146097 * b / 4
        let d = (4 * c + 3) / 1461
        let e = c - 1461 * d / 4
        let m = (5 * e + 2) / 153
        let day = e - (153 * m + 2) / 5 + 1
        let month = m + 3 - 12 * (m / 10)
        let year = 100 * b + d - 4800 + m / 10
        return LocalDay(raw: year, month, day)
    }

    public var julianDay: Int { LocalDay.julianDayNumber(year: year, month: month, day: day) }

    public init(julianDay: Int) { self = LocalDay.fromJulian(julianDay) }

    // MARK: Arithmetic

    public func adding(days: Int) -> LocalDay { LocalDay(julianDay: julianDay + days) }

    /// Number of days from `self` to `other` (positive if `other` is later).
    public func days(until other: LocalDay) -> Int { other.julianDay - julianDay }

    public func adding(months: Int) -> LocalDay {
        let total = (year * 12 + (month - 1)) + months
        let newYear = Int((Double(total) / 12).rounded(.down))
        let newMonth = total - newYear * 12 + 1
        let maxDay = LocalDay.daysIn(month: newMonth, year: newYear)
        return LocalDay(raw: newYear, newMonth, min(day, maxDay))
    }

    public func adding(years: Int) -> LocalDay { adding(months: years * 12) }

    /// ISO weekday: 1 = Monday … 7 = Sunday.
    public var isoWeekday: Int {
        // JDN mod 7: 0 = Monday
        ((julianDay % 7) + 7) % 7 + 1
    }

    public var isWeekend: Bool { isoWeekday >= 6 }

    public static func daysIn(month: Int, year: Int) -> Int {
        switch month {
        case 1, 3, 5, 7, 8, 10, 12: return 31
        case 4, 6, 9, 11: return 30
        default:
            let leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            return leap ? 29 : 28
        }
    }

    public var daysInMonth: Int { LocalDay.daysIn(month: month, year: year) }

    /// First day of the week containing `self`. `firstWeekday` is ISO (1 = Monday).
    public func startOfWeek(firstWeekday: Int = 1) -> LocalDay {
        let offset = (isoWeekday - firstWeekday + 7) % 7
        return adding(days: -offset)
    }

    public func endOfWeek(firstWeekday: Int = 1) -> LocalDay { startOfWeek(firstWeekday: firstWeekday).adding(days: 6) }
    public var startOfMonth: LocalDay { LocalDay(raw: year, month, 1) }
    public var endOfMonth: LocalDay { LocalDay(raw: year, month, daysInMonth) }
    public var quarter: Int { (month - 1) / 3 + 1 }
    public var startOfQuarter: LocalDay { LocalDay(raw: year, (quarter - 1) * 3 + 1, 1) }
    public var endOfQuarter: LocalDay { startOfQuarter.adding(months: 2).endOfMonth }
    public var startOfYear: LocalDay { LocalDay(raw: year, 1, 1) }
    public var endOfYear: LocalDay { LocalDay(raw: year, 12, 31) }
    public var dayOfYear: Int { julianDay - startOfYear.julianDay + 1 }

    /// ISO 8601 week number and week-based year.
    public var isoWeek: (week: Int, year: Int) {
        let thursday = adding(days: 4 - isoWeekday)
        let week = (thursday.dayOfYear - 1) / 7 + 1
        return (week, thursday.year)
    }

    // MARK: Conversion to Date

    /// Start of this day in `calendar`'s time zone. Handles days on which
    /// midnight does not exist due to DST by letting `Calendar` resolve it.
    public func startDate(in calendar: Calendar = .current) -> Date {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day
        c.hour = 0; c.minute = 0; c.second = 0
        if let date = calendar.date(from: c) { return calendar.startOfDay(for: date) }
        return Date(timeIntervalSince1970: 0)
    }

    /// A stable instant in the middle of the day (safe for charts/sorting).
    public func noon(in calendar: Calendar = .current) -> Date {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day; c.hour = 12
        return calendar.date(from: c) ?? startDate(in: calendar)
    }

    public func date(hour: Int, minute: Int, calendar: Calendar = .current) -> Date? {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day; c.hour = hour; c.minute = minute
        return calendar.date(from: c)
    }

    /// Age in full years on `self` for someone born on `birth`.
    public func age(since birth: LocalDay) -> Int {
        var age = year - birth.year
        if (month, day) < (birth.month, birth.day) { age -= 1 }
        return max(0, age)
    }
}

/// An inclusive range of local days.
public struct DayRange: Hashable, Codable, Sendable, Sequence {
    public var start: LocalDay
    public var end: LocalDay

    public init(start: LocalDay, end: LocalDay) {
        if end < start {
            self.start = end
            self.end = start
        } else {
            self.start = start
            self.end = end
        }
    }

    public var count: Int { start.days(until: end) + 1 }

    public func contains(_ day: LocalDay) -> Bool { day >= start && day <= end }

    public var days: [LocalDay] { (0..<count).map { start.adding(days: $0) } }

    public func makeIterator() -> IndexingIterator<[LocalDay]> { days.makeIterator() }

    public func clamped(to other: DayRange) -> DayRange? {
        let s = Swift.max(start, other.start)
        let e = Swift.min(end, other.end)
        return s <= e ? DayRange(start: s, end: e) : nil
    }

    public static func week(containing day: LocalDay, firstWeekday: Int = 1) -> DayRange {
        DayRange(start: day.startOfWeek(firstWeekday: firstWeekday), end: day.endOfWeek(firstWeekday: firstWeekday))
    }

    public static func month(containing day: LocalDay) -> DayRange {
        DayRange(start: day.startOfMonth, end: day.endOfMonth)
    }

    public static func quarter(containing day: LocalDay) -> DayRange {
        DayRange(start: day.startOfQuarter, end: day.endOfQuarter)
    }

    public static func year(containing day: LocalDay) -> DayRange {
        DayRange(start: day.startOfYear, end: day.endOfYear)
    }

    /// The last `n` days ending with (and including) `day`.
    public static func last(_ n: Int, endingOn day: LocalDay) -> DayRange {
        DayRange(start: day.adding(days: -(Swift.max(n, 1) - 1)), end: day)
    }

    /// Splits the range into consecutive weeks (clamped at the edges).
    public func weeks(firstWeekday: Int = 1) -> [DayRange] {
        var result: [DayRange] = []
        var cursor = start
        while cursor <= end {
            let weekEnd = Swift.min(cursor.endOfWeek(firstWeekday: firstWeekday), end)
            result.append(DayRange(start: cursor, end: weekEnd))
            cursor = weekEnd.adding(days: 1)
        }
        return result
    }

    public func months() -> [DayRange] {
        var result: [DayRange] = []
        var cursor = start
        while cursor <= end {
            let monthEnd = Swift.min(cursor.endOfMonth, end)
            result.append(DayRange(start: cursor, end: monthEnd))
            cursor = monthEnd.adding(days: 1)
        }
        return result
    }
}
