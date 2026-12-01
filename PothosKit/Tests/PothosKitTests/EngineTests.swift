import Foundation
import XCTest
@testable import PothosKit

final class GoalEngineTests: XCTestCase {
    let today = TestEnv.day("2026-11-30")

    func testNumericProgressIncludingDecreasingTargets() {
        var g = Goal(); g.baselineValue = 0; g.targetValue = 24; g.currentValue = 6
        XCTAssertEqual(GoalEngine.numericProgress(g), 0.25)
        var weight = Goal(); weight.baselineValue = 90; weight.targetValue = 80; weight.currentValue = 85
        XCTAssertEqual(GoalEngine.numericProgress(weight), 0.5)
        weight.currentValue = 95
        XCTAssertEqual(GoalEngine.numericProgress(weight), 0)
    }

    func testProgressFromMilestonesChildrenAndManual() {
        var parent = Goal()
        var a = Goal(); a.parentID = parent.id; a.manualProgress = 0.5
        var b = Goal(); b.parentID = parent.id; b.status = .completed
        var discarded = Goal(); discarded.parentID = parent.id; discarded.status = .discarded
        let goals = [parent, a, b, discarded]
        XCTAssertEqual(GoalEngine.progress(of: parent, goals: goals, milestones: []), 0.75)
        var m1 = Milestone(); m1.goalID = parent.id; m1.isDone = true
        let m2 = { var m = Milestone(); m.goalID = parent.id; return m }()
        XCTAssertEqual(GoalEngine.progress(of: parent, goals: goals, milestones: [m1, m2]), 0.5)
        // Cycle safety
        parent.parentID = a.id
        a.parentID = parent.id
        _ = GoalEngine.progress(of: parent, goals: [parent, a], milestones: [])
        b.manualProgress = 0
        discarded.manualProgress = 0
    }

    func testCycleDetection() {
        var a = Goal(); var b = Goal(); var c = Goal()
        b.parentID = a.id
        c.parentID = b.id
        let goals = [a, b, c]
        XCTAssertTrue(GoalEngine.wouldCreateCycle(goalID: a.id, newParentID: c.id, in: goals))
        XCTAssertFalse(GoalEngine.wouldCreateCycle(goalID: c.id, newParentID: a.id, in: goals))
        XCTAssertTrue(GoalEngine.wouldCreateCycle(goalID: a.id, newParentID: a.id, in: goals))
        a.dependsOnIDs = [b.id]
        b.dependsOnIDs = [c.id]
        XCTAssertTrue(GoalEngine.wouldCreateDependencyCycle(goalID: c.id, dependencyID: a.id, in: [a, b, c]))
        XCTAssertFalse(GoalEngine.wouldCreateDependencyCycle(goalID: a.id, dependencyID: c.id, in: [a, b, c]))
        XCTAssertEqual(GoalEngine.ancestors(of: c, in: goals).map(\.id), [a.id, b.id])
        let tree = GoalEngine.tree(goals)
        XCTAssertEqual(tree.map(\.depth), [0, 1, 2])
    }

    func testHealthSuggestsButNeverChanges() {
        var g = Goal()
        g.startDay = TestEnv.day("2026-01-01")
        g.targetDay = TestEnv.day("2026-12-31")
        g.manualProgress = 0.2
        g.status = .active
        let h = GoalEngine.health(of: g, progress: 0.2, today: today, goals: [g])
        XCTAssertTrue(h.isAtRisk)
        XCTAssertFalse(h.isOverdue)
        XCTAssertEqual(h.suggestedStatus, .atRisk)
        XCTAssertTrue(h.lacksNextAction)
        XCTAssertEqual(g.status, .active)
        g.targetDay = TestEnv.day("2026-11-01")
        XCTAssertTrue(GoalEngine.health(of: g, progress: 0.2, today: today, goals: [g]).isOverdue)
    }

    func testPriorityScore() {
        var g = Goal()
        g.strategicRelevance = 5; g.effort = 1
        g.scores.longTermBenefit = 5; g.scores.personalImportance = 5; g.scores.urgency = 5
        g.scores.crossAreaImpact = 5; g.scores.feasibility = 5
        XCTAssertEqual(GoalEngine.priorityScore(g, weights: PriorityWeights()).score, 100, accuracy: 0.001)
        var low = Goal()
        low.strategicRelevance = 1; low.effort = 5
        low.scores = GoalScores()
        low.scores.longTermBenefit = 1; low.scores.personalImportance = 1; low.scores.urgency = 1
        low.scores.crossAreaImpact = 1; low.scores.feasibility = 1
        XCTAssertEqual(GoalEngine.priorityScore(low, weights: PriorityWeights()).score, 0, accuracy: 0.001)
        var weights = PriorityWeights()
        weights = PriorityWeights()
        XCTAssertEqual(GoalEngine.suggestedOrder([low, g], weights: weights).first?.goal.id, g.id)
    }

    func testOverloadWarning() {
        let goals = (0..<6).map { _ -> Goal in var g = Goal(); g.priority = 5; return g }
        XCTAssertTrue(GoalEngine.isOverloaded(goals, limit: 5))
        XCTAssertFalse(GoalEngine.isOverloaded(Array(goals.prefix(5)), limit: 5))
    }
}

final class ReadingAndFinanceTests: XCTestCase {
    let today = TestEnv.day("2026-11-30")

    func testReadingStatsAndProjection() {
        var book = Book(); book.pageCount = 300; book.currentPage = 100; book.status = .reading
        var finished = Book(); finished.status = .finished; finished.finishDay = TestEnv.day("2026-11-10"); finished.pageCount = 200
        var s1 = ReadingSession(); s1.bookID = book.id; s1.day = TestEnv.day("2026-11-21"); s1.pagesRead = 50; s1.minutes = 40
        var s2 = ReadingSession(); s2.bookID = book.id; s2.day = TestEnv.day("2026-11-30"); s2.pagesRead = 50; s2.minutes = 50
        let stats = ReadingEngine.stats(books: [book, finished], sessions: [s1, s2], range: .month(containing: today), today: today)
        XCTAssertEqual(stats.booksFinished, 1)
        XCTAssertEqual(stats.pagesRead, 100)
        XCTAssertEqual(stats.minutesRead, 90)
        XCTAssertEqual(stats.readingDays, 2)
        XCTAssertEqual(stats.averageDailyMinutes, 3, accuracy: 0.001)
        XCTAssertEqual(stats.averagePagesPerBook, 200)
        // 100 pages in 10 days → 10 pages/day → 200 remaining → 20 days.
        XCTAssertEqual(ReadingEngine.projectedFinish(book, sessions: [s1, s2], today: today), today.adding(days: 20))
        XCTAssertNil(ReadingEngine.projectedFinish(book, sessions: [s1], today: today), "not enough data")
        let goal = ReadingEngine.yearGoal(books: [finished], year: 2026, goal: 24, today: today)
        XCTAssertEqual(goal.finished, 1)
        XCTAssertGreaterThan(goal.expected, 21)
    }

    func testFinanceScenarios() {
        var input = ScenarioInput()
        input.startCapital = 1000
        input.monthlySaving = 100
        input.years = 10
        input.annualReturn = 0
        input.inflation = 0
        let flat = FinanceCalculator.project(input)
        XCTAssertEqual(flat.count, 11)
        XCTAssertEqual(flat.last!.nominal, 13_000, accuracy: 0.01)
        XCTAssertEqual(flat.last!.contributed, 13_000, accuracy: 0.01)
        input.annualReturn = 0.05
        input.inflation = 0.02
        let grown = FinanceCalculator.project(input)
        XCTAssertGreaterThan(grown.last!.nominal, 13_000)
        XCTAssertLessThan(grown.last!.real, grown.last!.nominal)
        XCTAssertEqual(FinanceCalculator.independenceNumber(annualExpenses: 35_000, withdrawalRate: 0.035) ?? 0, 1_000_000, accuracy: 0.01)
        XCTAssertNil(FinanceCalculator.independenceNumber(annualExpenses: 0, withdrawalRate: 0.035))
        XCTAssertNotNil(FinanceCalculator.yearsToReach(20_000, input: input))
        input.years = 0
        XCTAssertEqual(FinanceCalculator.project(input).count, 1)
    }
}

final class BackupTests: XCTestCase {

    func testFullRoundTripReplace() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            Seeder.seedHabits(store)
            Seeder.seedBooks(store)
            Seeder.importSampleData(store)
            var d = StrategicDecision(); d.title = "Wechsel?"; d.options = [DecisionOption(title: "A")]; d.criteria = [DecisionCriterion(name: "Lernen", weight: 5)]
            d.options[0].scores[d.criteria[0].id.uuidString] = 8
            store.save(d)
            store.flush()
            let data = try BackupCodec.makeBackup(records: try store.allRecords(), media: ["cover.jpg": Data([1, 2, 3])], appVersion: "1.0")
            let envelope = try BackupCodec.read(data)
            let report = BackupCodec.validate(envelope)
            XCTAssertTrue(report.invalid.isEmpty)
            XCTAssertEqual(report.totalValid, try store.allRecords().count)
            XCTAssertEqual(BackupCodec.media(of: envelope)["cover.jpg"], Data([1, 2, 3]))

            let (restored, _) = try makeStore()
            try restored.importRecords(report.validRecords, mode: .replace)
            for kind in EntityKind.allCases {
                XCTAssertEqual(restored.count(of: kind), store.count(of: kind), "\(kind)")
            }
            XCTAssertEqual(restored.decisions.items.first?.matrixScore(for: restored.decisions.items.first!.options[0]) ?? 0, 80, accuracy: 0.001)
            XCTAssertEqual(Set(restored.goals.items.map(\.title)), Set(store.goals.items.map(\.title)))
        }
    }

    func testMergeKeepsNewerVersions() throws {
        try onMain {
            let (store, clock) = try makeStore()
            var g = Goal(); g.title = "Lokal neu"
            store.saveGoal(g)
            store.flush()
            let localRecords = try store.allRecords()
            // Older backup version of the same goal plus a new goal.
            var older = localRecords[0]
            var oldGoal = g; oldGoal.title = "Backup alt"
            older.payload = try PothosCoding.makeEncoder().encode(oldGoal)
            older.updatedAt = clock.now.addingTimeInterval(-3600)
            var other = Goal(); other.title = "Neu aus Backup"
            let otherRecord = StoredRecord(id: other.id, kind: "goal", schemaVersion: 1, updatedAt: clock.now, payload: try PothosCoding.makeEncoder().encode(other))
            let result = try store.importRecords([older, otherRecord], mode: .merge)
            XCTAssertEqual(result.inserted, 1)
            XCTAssertEqual(result.skipped, 1)
            XCTAssertEqual(store.goals.item(g.id)?.title, "Lokal neu")
            XCTAssertEqual(store.goals.items.count, 2)
            // Newer backup wins.
            var newer = older
            newer.updatedAt = clock.now.addingTimeInterval(3600)
            let r2 = try store.importRecords([newer], mode: .merge)
            XCTAssertEqual(r2.updated, 1)
            XCTAssertEqual(store.goals.item(g.id)?.title, "Backup alt")
            other.title = ""
        }
    }

    func testInvalidInputs() throws {
        XCTAssertThrowsError(try BackupCodec.read(Data("not json".utf8))) { XCTAssertEqual($0 as? BackupError, .notABackup) }
        XCTAssertThrowsError(try BackupCodec.read(Data("{\"hello\":1}".utf8))) { XCTAssertEqual($0 as? BackupError, .notABackup) }
        let future = """
        {"format":"pothos.backup","schemaVersion":99,"createdAt":"2026-11-30T10:00:00Z","appVersion":"9","recordCount":0,"records":[],"media":[]}
        """
        XCTAssertThrowsError(try BackupCodec.read(Data(future.utf8))) { XCTAssertEqual($0 as? BackupError, .newerSchema(99)) }
        let mixed = """
        {"format":"pothos.backup","schemaVersion":1,"createdAt":"2026-11-30T10:00:00Z","appVersion":"1","recordCount":3,"records":[
          {"kind":"goal","id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","updatedAt":"2026-11-30T10:00:00Z","data":{"title":"broken"}},
          {"kind":"alien","id":"7F9619FF-8B86-D011-B42D-00C04FC964FF","updatedAt":"2026-11-30T10:00:00Z","data":{}},
          {"kind":"goal","id":"8F9619FF-8B86-D011-B42D-00C04FC964FF","updatedAt":"2026-11-30T10:00:00.123Z","data":\(String(data: try PothosCoding.makeEncoder().encode(Goal()), encoding: .utf8)!)}
        ],"media":[{"name":"../evil","base64":"AQID"}]}
        """
        let envelope = try BackupCodec.read(Data(mixed.utf8))
        let report = BackupCodec.validate(envelope)
        XCTAssertEqual(report.totalValid, 1)
        XCTAssertEqual(report.invalid.count, 1)
        XCTAssertEqual(report.unknownKinds["alien"], 1)
        XCTAssertTrue(BackupCodec.media(of: envelope).isEmpty, "path traversal rejected")
    }

    func testMigrationPipeline() throws {
        SchemaMigrator.steps[0] = { kind, payload in
            if kind == "goal", payload["title"] == nil { payload["title"] = .string("Migriert") }
        }
        defer { SchemaMigrator.steps[0] = nil }
        var goal = Goal()
        goal.title = "x"
        var json = try PothosCoding.makeDecoder().decode(JSONValue.self, from: PothosCoding.makeEncoder().encode(goal))
        json["title"] = nil
        let migrated = try SchemaMigrator.migrate(kind: "goal", payload: json, from: 0, to: 1)
        XCTAssertEqual(migrated["title"]?.stringValue, "Migriert")
        let record = StoredRecord(id: goal.id, kind: "goal", schemaVersion: 0, updatedAt: Date(), payload: try PothosCoding.makeEncoder().encode(json))
        let migratedRecord = try SchemaMigrator.migrate(record: record)
        XCTAssertEqual(migratedRecord.schemaVersion, PothosSchema.currentVersion)
        XCTAssertEqual(try PothosCoding.makeDecoder().decode(Goal.self, from: migratedRecord.payload).title, "Migriert")
    }

    func testUnreadableRecordsArePreserved() throws {
        try onMain {
            let alien = StoredRecord(id: UUID(), kind: "fromTheFuture", schemaVersion: 1, updatedAt: Date(), payload: Data("{}".utf8))
            let newer = StoredRecord(id: UUID(), kind: "goal", schemaVersion: 7, updatedAt: Date(), payload: Data("{}".utf8))
            let backend = InMemoryBackend(records: [alien, newer])
            let (store, _) = try makeStore(backend: backend)
            XCTAssertEqual(store.unreadableRecords.count, 2)
            XCTAssertEqual(try store.allRecords().count, 2)
            XCTAssertEqual(backend.records.count, 2, "never deleted")
        }
    }

    func testCSVEscapingAndExports() throws {
        XCTAssertEqual(CSVWriter.escape("a,b"), "\"a,b\"")
        XCTAssertEqual(CSVWriter.escape("Sag \"Hallo\""), "\"Sag \"\"Hallo\"\"\"")
        XCTAssertEqual(CSVWriter.escape("plain"), "plain")
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            Seeder.seedHabits(store)
            Seeder.importSampleData(store)
            for export in CSVExport.allCases {
                let csv = export.make(store: store)
                XCTAssertFalse(csv.isEmpty, export.rawValue)
            }
            XCTAssertTrue(CSVExport.habitLogs.make(store: store).hasPrefix("day,habit,value,unit,state,completed,note"))
            let report = AnnualReportBuilder.build(store: store, year: 2026)
            let md = MarkdownExport.annualReport(report)
            XCTAssertTrue(md.contains("# Jahresbericht 2026"))
            XCTAssertTrue(MarkdownExport.journal(store.journal.items).contains("Über Kontrolle"))
        }
    }
}

final class NotificationPlannerTests: XCTestCase {
    func ctx(_ mutate: (inout AppSettings) -> Void = { _ in }) -> NotificationContext {
        var s = AppSettings()
        for k in NotificationKind.allCases { s.setNotification(k, k.defaultSetting) }
        mutate(&s)
        return NotificationContext(settings: s)
    }

    func testDefaultsMatchSpecification() {
        let plan = NotificationPlanner.plan(ctx(), now: TestEnv.date("2026-11-30", hour: 10), calendar: TestEnv.berlin)
        let byID = Dictionary(uniqueKeysWithValues: plan.map { ($0.id, $0) })
        XCTAssertEqual(byID["pothos.morning"]?.trigger, .daily(hour: 7, minute: 0))
        XCTAssertEqual(byID["pothos.evening"]?.trigger, .daily(hour: 21, minute: 0))
        XCTAssertNil(byID["pothos.reading"], "reading reminder is optional (off by default)")
        XCTAssertEqual(byID["pothos.review.weekly"]?.trigger, .weekly(isoWeekday: 7, hour: 18, minute: 0))
        XCTAssertEqual(byID["pothos.review.annual"]?.trigger, .yearly(month: 12, day: 31, hour: 17, minute: 0))
        XCTAssertEqual(byID["pothos.review.monthly.2026-11"]?.trigger, .once(day: TestEnv.day("2026-11-30"), hour: 18, minute: 0))
        XCTAssertEqual(byID["pothos.review.monthly.2026-12"]?.trigger, .once(day: TestEnv.day("2026-12-31"), hour: 18, minute: 0))
        XCTAssertEqual(byID["pothos.review.quarterly.2026-Q4"]?.trigger, .once(day: TestEnv.day("2026-12-31"), hour: 18, minute: 0))
        XCTAssertEqual(byID["pothos.review.quarterly.2027-Q1"]?.trigger, .once(day: TestEnv.day("2027-03-31"), hour: 18, minute: 0))
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count, "identifiers are unique")
        XCTAssertEqual(byID["pothos.morning"]?.deepLink, "pothos://checkin/morning")
    }

    func testPastOneOffsAreSkippedAndDisabledRemoved() {
        let plan = NotificationPlanner.plan(ctx { $0.setNotification(.morning, NotificationSetting(enabled: false, hour: 7, minute: 0)) },
                                            now: TestEnv.date("2026-11-30", hour: 19), calendar: TestEnv.berlin)
        XCTAssertFalse(plan.contains { $0.id == "pothos.morning" })
        XCTAssertFalse(plan.contains { $0.id == "pothos.review.monthly.2026-11" }, "18:00 already passed")
    }

    func testDeterministicAndCapped() {
        var c = ctx()
        c.goals = (0..<100).map { i in
            var g = Goal(); g.title = "Ziel \(i)"; g.targetDay = TestEnv.day("2026-12-20").adding(days: i); return g
        }
        let now = TestEnv.date("2026-11-30")
        let a = NotificationPlanner.plan(c, now: now, calendar: TestEnv.berlin, limit: 60)
        let b = NotificationPlanner.plan(c, now: now, calendar: TestEnv.berlin, limit: 60)
        XCTAssertEqual(a, b)
        XCTAssertLessThanOrEqual(a.count, 60)
        XCTAssertTrue(a.contains { $0.id == "pothos.morning" }, "core rituals are kept first")
        let goalNote = a.first { $0.id == "pothos.goal.\(c.goals[0].id.uuidString)" }
        XCTAssertEqual(goalNote?.trigger, .once(day: TestEnv.day("2026-12-17"), hour: 8, minute: 0))
    }

    func testAppleWeekdayMapping() {
        XCTAssertEqual(PlannedNotification.appleWeekday(fromISO: 7), 1) // Sunday
        XCTAssertEqual(PlannedNotification.appleWeekday(fromISO: 1), 2) // Monday
        XCTAssertEqual(PlannedNotification.appleWeekday(fromISO: 6), 7) // Saturday
    }

    func testDeepLinksRoundTrip() {
        let id = UUID()
        for link in [DeepLink.today, .morningCheckIn, .eveningCheckIn, .library, .book(id), .review(.quarterly), .goal(id), .decision(id), .knowledgeReview, .habits, .strategy, .journal] {
            XCTAssertEqual(DeepLink(url: link.url), link)
        }
        XCTAssertNil(DeepLink(url: "https://example.com"))
    }
}

final class AnalyticsAndMentorTests: XCTestCase {

    func testScoresOnlyUseAvailableData() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            let range = DayRange.last(7, endingOn: store.today)
            let empty = AnalyticsEngine.activityIndex(store: store, range: range)
            // Only check-ins exist as a possible component without data → not a failure but 0 of n.
            XCTAssertNil(AnalyticsEngine.habitComponent(store, range: range, pillar: nil).value)
            XCTAssertNil(AnalyticsEngine.challengeComponent(store, range: range, pillar: nil).value)
            XCTAssertNil(AnalyticsEngine.goalMaintenance(store, range: range).value)
            _ = empty

            var h = makeHabit(start: "2026-11-24")
            h.pillar = .aristotle
            store.saveHabit(h)
            for offset in 1...6 { store.setHabitValue(h, day: store.today.adding(days: -offset), value: 1) }
            let comp = AnalyticsEngine.habitComponent(store, range: range, pillar: .aristotle)
            XCTAssertEqual(comp.value, 1)
            XCTAssertEqual(comp.denominator, 6, "today is not yet due")
            XCTAssertNil(AnalyticsEngine.habitComponent(store, range: range, pillar: .machiavelli).value)
            let aristotle = AnalyticsEngine.pillarScore(.aristotle, store: store, range: range)
            XCTAssertNotNil(aristotle.value)
        }
    }

    func testActivityIndexRenormalisesWeights() {
        let range = DayRange.last(7, endingOn: TestEnv.day("2026-11-30"))
        let score = CompositeScore(title: "", explanation: "", components: [
            ScoreComponent(key: "a", label: "", explanation: "", numerator: 1, denominator: 1, weight: 30),
            ScoreComponent(key: "b", label: "", explanation: "", numerator: 0, denominator: 0, weight: 70)
        ], range: range)
        XCTAssertEqual(score.value, 100)
        let none = CompositeScore(title: "", explanation: "", components: [], range: range)
        XCTAssertNil(none.value)
    }

    func testCheckInComponentDoesNotExpectTodaysEvening() throws {
        try onMain {
            let (store, _) = try makeStore()
            var m = MorningCheckIn(); m.day = store.today
            store.saveMorningCheckIn(m, mission: "", priorities: [])
            let c = AnalyticsEngine.checkInComponent(store, range: DayRange(start: store.today, end: store.today))
            XCTAssertEqual(c.value, 1)
        }
    }

    func testMentorRulesUseRealData() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            XCTAssertFalse(MentorEngine.insights(store).contains { $0.id == "goals.nextAction" })
            for i in 0..<6 {
                var g = Goal(); g.title = "G\(i)"; g.priority = 5
                store.saveGoal(g)
            }
            let ids = MentorEngine.insights(store).map(\.id)
            XCTAssertTrue(ids.contains("goals.nextAction"))
            XCTAssertTrue(ids.contains("goals.overload"))
            XCTAssertTrue(MentorEngine.insights(store).allSatisfy { !$0.evidence.isEmpty })
        }
    }

    func testChallengeSuggestionIsDeterministicAndRespectsDeclines() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            let a = ChallengeEngine.suggestion(store, day: store.today)
            let b = ChallengeEngine.suggestion(store, day: store.today)
            XCTAssertNotNil(a)
            XCTAssertEqual(a?.id, b?.id)
            store.setChallenge(a!, day: store.today.adding(days: -1), status: .declined)
            XCTAssertNotEqual(ChallengeEngine.suggestion(store, day: store.today)?.id, a?.id)
            store.updateSettings { $0.challengeFrequency = .off }
            XCTAssertNil(ChallengeEngine.suggestion(store, day: store.today))
        }
    }

    func testReviewPeriodsAndOnThisDay() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            // First use today: periods before first use are never suggested or due.
            XCTAssertEqual(ReviewEngine.suggestedPeriod(.weekly, store: store).start, TestEnv.day("2026-11-30"))
            XCTAssertFalse(ReviewEngine.isDue(.weekly, store: store))
            XCTAssertFalse(ReviewEngine.isDue(.quarterly, store: store))
            XCTAssertFalse(ReviewEngine.isDue(.annual, store: store))
            // With data from the previous week: suggest and flag the previous week.
            var m = MorningCheckIn(); m.day = TestEnv.day("2026-11-20")
            store.save(m)
            XCTAssertEqual(ReviewEngine.suggestedPeriod(.weekly, store: store).start, TestEnv.day("2026-11-23"))
            XCTAssertTrue(ReviewEngine.isDue(.weekly, store: store))
            // 30 Nov is the last day of the month → current month.
            XCTAssertEqual(ReviewEngine.suggestedPeriod(.monthly, store: store).start, TestEnv.day("2026-11-01"))
            var e = JournalEntry(); e.day = TestEnv.day("2025-11-30"); e.title = "Damals"
            store.save(e)
            XCTAssertTrue(ReviewEngine.onThisDay(store: store).contains { $0.title == "Damals" })
            XCTAssertFalse(ReviewEngine.stats(store: store, range: .month(containing: store.today)).isEmpty)
        }
    }
}
