import Foundation

public struct ReadingStats: Equatable, Sendable {
    public var booksFinished = 0
    public var pagesRead = 0
    public var minutesRead = 0
    public var sessions = 0
    public var readingDays = 0
    /// Average reading minutes per calendar day in the range (up to today).
    public var averageDailyMinutes: Double = 0
    /// Average page count of books finished in the range.
    public var averagePagesPerBook: Double?
    public var finishedPerMonth: [(month: LocalDay, count: Int)] = []

    public static func == (a: ReadingStats, b: ReadingStats) -> Bool {
        a.booksFinished == b.booksFinished && a.pagesRead == b.pagesRead && a.minutesRead == b.minutesRead
            && a.sessions == b.sessions && a.readingDays == b.readingDays
    }
    public init() {}
}

public enum ReadingEngine {

    /// Progress 0…1 based on pages, audio minutes or manual percentage.
    public static func progress(_ book: Book) -> Double {
        if book.status == .finished { return 1 }
        switch book.format {
        case .audiobook:
            if let total = book.audioMinutesTotal, total > 0 {
                return (Double(book.audioMinutesCurrent) / Double(total)).clamped(0, 1)
            }
        case .physical, .ebook:
            if let total = book.pageCount, total > 0 {
                return (Double(book.currentPage) / Double(total)).clamped(0, 1)
            }
        }
        return (book.manualProgress ?? 0).clamped(0, 1)
    }

    public static func positionText(_ book: Book) -> String {
        let lang = AppLanguage.current
        switch book.format {
        case .audiobook:
            if let total = book.audioMinutesTotal { return "\(book.audioMinutesCurrent) / \(total) " + L("Min.", "min")(lang) }
            return NumberText.percent(progress(book))
        case .physical, .ebook:
            if let total = book.pageCount { return L("Seite", "Page")(lang) + " \(book.currentPage) / \(total)" }
            if book.currentPage > 0 { return L("Seite", "Page")(lang) + " \(book.currentPage)" }
            return NumberText.percent(progress(book))
        }
    }

    public static func stats(books: [Book], sessions: [ReadingSession], range: DayRange, today: LocalDay) -> ReadingStats {
        var s = ReadingStats()
        let inRange = sessions.filter { range.contains($0.day) }
        let audioIDs = Set(books.filter { $0.format == .audiobook }.map(\.id))
        s.sessions = inRange.count
        s.pagesRead = inRange.filter { !audioIDs.contains($0.bookID) }.reduce(0) { $0 + $1.pagesRead }
        s.minutesRead = inRange.reduce(0) { $0 + $1.minutes }
        s.readingDays = Set(inRange.map(\.day)).count
        let finished = books.filter { $0.status == .finished && $0.finishDay.map(range.contains) == true }
        s.booksFinished = finished.count
        let pageCounts = finished.compactMap(\.pageCount).filter { $0 > 0 }
        s.averagePagesPerBook = pageCounts.isEmpty ? nil : Double(pageCounts.reduce(0, +)) / Double(pageCounts.count)
        let effectiveEnd = min(range.end, today)
        let days = range.start <= effectiveEnd ? range.start.days(until: effectiveEnd) + 1 : 0
        s.averageDailyMinutes = days > 0 ? Double(s.minutesRead) / Double(days) : 0
        let grouped = Dictionary(grouping: finished, by: { $0.finishDay!.startOfMonth })
        s.finishedPerMonth = range.months().map { m in (m.start.startOfMonth, grouped[m.start.startOfMonth]?.count ?? 0) }
        return s
    }

    /// Expected finish day based on the pace of the last 30 days.
    /// Returns nil when there is not enough data (≥ 2 sessions with progress).
    public static func projectedFinish(_ book: Book, sessions: [ReadingSession], today: LocalDay) -> LocalDay? {
        guard book.status != .finished else { return nil }
        let isAudio = book.format == .audiobook
        let total = isAudio ? book.audioMinutesTotal : book.pageCount
        guard let total, total > 0 else { return nil }
        let current = isAudio ? book.audioMinutesCurrent : book.currentPage
        let remaining = total - current
        guard remaining > 0 else { return today }
        let window = DayRange.last(30, endingOn: today)
        let recent = sessions.filter { $0.bookID == book.id && window.contains($0.day) }
        guard recent.count >= 2, let first = recent.map(\.day).min() else { return nil }
        let amount = recent.reduce(0) { $0 + (isAudio ? $1.minutes : $1.pagesRead) }
        guard amount > 0 else { return nil }
        let days = max(1, first.days(until: today) + 1)
        let perDay = Double(amount) / Double(days)
        return today.adding(days: Int((Double(remaining) / perDay).rounded(.up)))
    }

    /// Yearly reading goal: finished, goal, and the number expected by today.
    public static func yearGoal(books: [Book], year: Int, goal: Int, today: LocalDay) -> (finished: Int, goal: Int, expected: Double) {
        let finished = books.filter { $0.status == .finished && $0.finishDay?.year == year }.count
        let range = DayRange.year(containing: LocalDay(year: year, month: 1, day: 1))
        let elapsed: Double
        if today.year > year { elapsed = 1 } else if today.year < year { elapsed = 0 } else {
            elapsed = Double(today.dayOfYear) / Double(range.count)
        }
        return (finished, goal, Double(goal) * elapsed)
    }
}

// MARK: - Finance

public struct ScenarioInput: Codable, Hashable, Sendable {
    public var startCapital: Double = 10_000
    public var monthlySaving: Double = 500
    public var years: Int = 20
    /// Expected nominal annual return, e.g. 0.05.
    public var annualReturn: Double = 0.05
    /// Expected annual inflation, e.g. 0.02.
    public var inflation: Double = 0.02
    /// Annual increase of the monthly saving rate, e.g. 0.02.
    public var savingGrowth: Double = 0
    public init() {}
}

public struct ScenarioPoint: Hashable, Sendable, Identifiable {
    public var id: Int { year }
    public let year: Int
    public let contributed: Double
    public let nominal: Double
    /// Value in today's purchasing power.
    public let real: Double
}

/// Hypothetical projections only – no forecasts, no guarantees.
public enum FinanceCalculator {

    public static func project(_ input: ScenarioInput) -> [ScenarioPoint] {
        let years = max(0, min(input.years, 80))
        let monthlyRate = pow(1 + input.annualReturn, 1.0 / 12.0) - 1
        var value = input.startCapital
        var contributed = input.startCapital
        var saving = input.monthlySaving
        var points = [ScenarioPoint(year: 0, contributed: contributed, nominal: value, real: value)]
        for year in 1...max(1, years) where years > 0 {
            for _ in 0..<12 {
                value = value * (1 + monthlyRate) + saving
                contributed += saving
            }
            let real = value / pow(1 + input.inflation, Double(year))
            points.append(ScenarioPoint(year: year, contributed: contributed, nominal: value, real: real))
            saving *= (1 + input.savingGrowth)
        }
        return points
    }

    /// Capital needed to cover `annualExpenses` at a given withdrawal rate.
    public static func independenceNumber(annualExpenses: Double, withdrawalRate: Double) -> Double? {
        guard annualExpenses > 0, withdrawalRate > 0 else { return nil }
        return annualExpenses / withdrawalRate
    }

    /// First year in which the (real or nominal) value reaches `target`.
    public static func yearsToReach(_ target: Double, input: ScenarioInput, real: Bool = true) -> Int? {
        var copy = input
        copy.years = 80
        return project(copy).first { (real ? $0.real : $0.nominal) >= target }?.year
    }
}
