import Foundation
import XCTest
@testable import PothosKit

final class StoreTests: XCTestCase {

    func testAllEntityKindsRegistered() throws {
        try onMain {
            let (store, _) = try makeStore()
            XCTAssertEqual(store.registeredKinds, Set(EntityKind.allCases))
        }
    }

    func testHabitLogsAreUniquePerDay() throws {
        try onMain {
            let (store, _) = try makeStore()
            let h = makeHabit(tracking: .duration, target: 30)
            store.saveHabit(h)
            store.setHabitValue(h, day: store.today, value: 10)
            store.setHabitValue(h, day: store.today, value: 35)
            XCTAssertEqual(store.habitLogs.items.count, 1)
            XCTAssertEqual(store.habitLog(habitID: h.id, day: store.today)?.value, 35)
            store.toggleHabit(h, day: store.today) // complete → remove
            XCTAssertNil(store.habitLog(habitID: h.id, day: store.today))
            store.toggleHabit(h, day: store.today)
            XCTAssertEqual(store.habitLog(habitID: h.id, day: store.today)?.value, 30)
        }
    }

    func testDuplicatesInBackendAreRemovedOnLoad() throws {
        try onMain {
            let encoder = PothosCoding.makeEncoder()
            let habitID = UUID()
            var a = HabitLog(); a.habitID = habitID; a.day = TestEnv.day("2026-11-29"); a.value = 1
            var b = HabitLog(); b.habitID = habitID; b.day = TestEnv.day("2026-11-29"); b.value = 2
            var m1 = MorningCheckIn(); m1.day = TestEnv.day("2026-11-29"); m1.energy = 3
            var m2 = MorningCheckIn(); m2.day = TestEnv.day("2026-11-29"); m2.energy = 8
            let old = Date(timeIntervalSince1970: 1_000)
            let new = Date(timeIntervalSince1970: 2_000)
            let backend = InMemoryBackend(records: [
                StoredRecord(id: a.id, kind: "habitLog", schemaVersion: 1, updatedAt: old, payload: try encoder.encode(a)),
                StoredRecord(id: b.id, kind: "habitLog", schemaVersion: 1, updatedAt: new, payload: try encoder.encode(b)),
                StoredRecord(id: m1.id, kind: "morningCheckIn", schemaVersion: 1, updatedAt: new, payload: try encoder.encode(m1)),
                StoredRecord(id: m2.id, kind: "morningCheckIn", schemaVersion: 1, updatedAt: old, payload: try encoder.encode(m2))
            ])
            let (store, _) = try makeStore(backend: backend)
            XCTAssertEqual(store.habitLogs.items.count, 1)
            XCTAssertEqual(store.habitLogs.items.first?.value, 2)
            XCTAssertEqual(store.mornings.items.count, 1)
            XCTAssertEqual(store.mornings.items.first?.energy, 3)
            XCTAssertEqual(backend.records.count, 2, "duplicates must be deleted from the backend too")
        }
    }

    func testCheckInsAreUniquePerDayAndCompleteHabits() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            Seeder.seedHabits(store)
            var m = MorningCheckIn()
            m.day = store.today
            m.energy = 7
            store.saveMorningCheckIn(m, mission: "Mission", priorities: [DailyPriority(text: "A"), DailyPriority(text: ""), DailyPriority(text: "B")])
            var again = MorningCheckIn()
            again.day = store.today
            again.energy = 9
            store.saveMorningCheckIn(again, mission: "Neue Mission", priorities: [DailyPriority(text: "C")])
            XCTAssertEqual(store.mornings.items.count, 1)
            XCTAssertEqual(store.morning(for: store.today)?.energy, 9)
            XCTAssertEqual(store.dailyPlan(for: store.today)?.mission, "Neue Mission")
            XCTAssertEqual(store.dailyPlans.items.count, 1)
            let habit = try XCTUnwrap(store.habits.items.first { $0.templateKey == "morningCheckIn" })
            XCTAssertTrue(HabitEngine.isCompleted(habit, log: store.habitLog(habitID: habit.id, day: store.today)))

            var e = EveningCheckIn()
            e.day = store.today
            e.ratings[RatingDimension.discipline.rawValue] = 6
            store.saveEveningCheckIn(e)
            store.saveEveningCheckIn(e)
            XCTAssertEqual(store.evenings.items.count, 1)
            let evening = try XCTUnwrap(store.habits.items.first { $0.templateKey == "eveningReflection" })
            XCTAssertNotNil(store.habitLog(habitID: evening.id, day: store.today))
        }
    }

    func testDataSurvivesRestart() throws {
        try onMain {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent("pothos-test-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: dir) }
            let url = dir.appendingPathComponent("db.json")
            let clock = TestClock(TestEnv.date("2026-11-30"))
            do {
                let (store, _) = try makeStore(backend: JSONFileBackend(url: url), clock: clock)
                Seeder.seedBaseConfiguration(store)
                var g = Goal()
                g.title = "Ziel"
                g.targetDay = TestEnv.day("2027-06-30")
                store.saveGoal(g)
                var b = Book()
                b.title = "Selbstbetrachtungen"
                store.saveBook(b)
                store.flush()
                XCTAssertFalse(store.hasPendingChanges)
            }
            let (reloaded, _) = try makeStore(backend: JSONFileBackend(url: url), clock: clock)
            XCTAssertEqual(reloaded.goals.items.first?.title, "Ziel")
            XCTAssertEqual(reloaded.goals.items.first?.targetDay, TestEnv.day("2027-06-30"))
            XCTAssertEqual(reloaded.books.items.count, 1)
            XCTAssertEqual(reloaded.lifeAreas.items.count, 10)
            XCTAssertEqual(reloaded.horizons.items.count, 10)
        }
    }

    func testFailedWritesAreRetried() throws {
        try onMain {
            let backend = InMemoryBackend()
            let (store, _) = try makeStore(backend: backend)
            backend.failNextApply = true
            var g = Goal(); g.title = "A"
            store.saveGoal(g)
            store.flush()
            XCTAssertNotNil(store.lastSaveError)
            XCTAssertTrue(store.hasPendingChanges)
            store.flush()
            XCTAssertNil(store.lastSaveError)
            XCTAssertEqual(backend.records.count, 1)
        }
    }

    func testUndoDeletionRestoresCascade() throws {
        try onMain {
            let backend = InMemoryBackend()
            let (store, _) = try makeStore(backend: backend)
            let h = makeHabit()
            store.saveHabit(h)
            store.setHabitValue(h, day: store.today, value: 1)
            store.setHabitValue(h, day: store.today.adding(days: -1), value: 1)
            store.flush()
            store.deleteHabit(h)
            store.flush()
            XCTAssertTrue(store.habits.items.isEmpty)
            XCTAssertTrue(store.habitLogs.items.isEmpty)
            XCTAssertTrue(backend.records.isEmpty)
            store.undoLastDeletion()
            store.flush()
            XCTAssertEqual(store.habits.items.count, 1)
            XCTAssertEqual(store.habitLogs.items.count, 2)
            XCTAssertEqual(backend.records.count, 3)
        }
    }

    func testDeleteGoalCascade() throws {
        try onMain {
            let (store, _) = try makeStore()
            var root = Goal(); root.title = "Root"
            store.saveGoal(root)
            var mid = Goal(); mid.title = "Mid"; mid.parentID = root.id
            store.saveGoal(mid)
            var leaf = Goal(); leaf.title = "Leaf"; leaf.parentID = mid.id
            store.saveGoal(leaf)
            var other = Goal(); other.title = "Other"; other.dependsOnIDs = [mid.id]
            store.saveGoal(other)
            var m = Milestone(); m.goalID = mid.id; m.title = "M"
            store.save(m)
            store.deleteGoal(mid)
            XCTAssertNil(store.goals.item(mid.id))
            XCTAssertEqual(store.goals.item(leaf.id)?.parentID, root.id)
            XCTAssertEqual(store.goals.item(other.id)?.dependsOnIDs, [])
            XCTAssertTrue(store.milestones.items.isEmpty)
        }
    }

    func testGoalHistoryAndCompletionDate() throws {
        try onMain {
            let (store, clock) = try makeStore()
            var g = Goal(); g.title = "Lesen"; g.targetValue = 24; g.currentValue = 2
            store.saveGoal(g)
            g = store.goals.item(g.id)!
            g.currentValue = 5
            clock.now = clock.now.addingTimeInterval(3600)
            store.saveGoal(g)
            g = store.goals.item(g.id)!
            XCTAssertEqual(g.history.count, 1)
            XCTAssertEqual(g.history.first?.field, "currentValue")
            g.status = .completed
            store.saveGoal(g)
            XCTAssertNotNil(store.goals.item(g.id)?.completedAt)
            XCTAssertEqual(store.progress(of: store.goals.item(g.id)!), 1)
        }
    }

    func testReadingSessionsAdvanceBook() throws {
        try onMain {
            let (store, _) = try makeStore()
            var b = Book(); b.title = "Ethik"; b.pageCount = 100; b.status = .next
            store.saveBook(b)
            var s = ReadingSession(); s.bookID = b.id; s.day = store.today; s.pagesRead = 30; s.minutes = 25
            var result = store.addReadingSession(s)
            XCTAssertEqual(result.book?.currentPage, 30)
            XCTAssertEqual(result.book?.status, .reading)
            XCTAssertEqual(result.book?.startDay, store.today)
            XCTAssertFalse(result.reachedEnd)
            var s2 = ReadingSession(); s2.bookID = b.id; s2.day = store.today; s2.endPosition = 120; s2.minutes = 60
            result = store.addReadingSession(s2)
            XCTAssertEqual(result.book?.currentPage, 100)
            XCTAssertTrue(result.reachedEnd)
            XCTAssertEqual(store.sessions(for: b.id).last?.pagesRead, 90)
            store.finishBook(result.book!)
            XCTAssertEqual(store.books.item(b.id)?.status, .finished)
            XCTAssertEqual(ReadingEngine.progress(store.books.item(b.id)!), 1)

            var audio = Book(); audio.format = .audiobook; audio.audioMinutesTotal = 600
            store.saveBook(audio)
            var s3 = ReadingSession(); s3.bookID = audio.id; s3.day = store.today; s3.minutes = 45
            store.addReadingSession(s3)
            XCTAssertEqual(store.books.item(audio.id)?.audioMinutesCurrent, 45)
            XCTAssertEqual(ReadingEngine.progress(store.books.item(audio.id)!), 0.075, accuracy: 0.0001)
        }
    }

    func testIdentityIsVersionedPerDay() throws {
        try onMain {
            let (store, clock) = try makeStore()
            store.saveIdentity(answers: ["today": "A"])
            store.saveIdentity(answers: ["today": "B"])
            XCTAssertEqual(store.identitySnapshots.items.count, 1)
            store.saveIdentity(answers: ["today": "B"]) // unchanged → no new version
            clock.now = TestEnv.date("2026-12-01")
            store.saveIdentity(answers: ["today": "C"])
            XCTAssertEqual(store.identitySnapshots.items.count, 2)
            XCTAssertEqual(store.currentIdentity?.answers["today"], "C")
            XCTAssertEqual(store.identityHistory.last?.answers["today"], "B")
        }
    }

    func testManifestoAndVisionVersions() throws {
        try onMain {
            let (store, _) = try makeStore()
            store.saveManifesto(text: "Eins", showOnDashboard: true)
            store.saveManifesto(text: "Zwei", showOnDashboard: true)
            XCTAssertEqual(store.manifesto?.versions.map(\.text), ["Eins"])
            var v = VisionEntry(); v.statement = "Alt"
            store.saveVision(v)
            v = store.visions.item(v.id)!
            v.statement = "Neu"
            store.saveVision(v)
            XCTAssertEqual(store.visions.item(v.id)?.versions.map(\.text), ["Alt"])
        }
    }

    func testHabitTargetChangesAreRecorded() throws {
        try onMain {
            let (store, clock) = try makeStore()
            var h = makeHabit(tracking: .duration, target: 30, start: "2026-11-01")
            store.saveHabit(h)
            h = store.habits.item(h.id)!
            XCTAssertEqual(h.targetHistory.count, 1)
            clock.now = TestEnv.date("2026-12-05")
            h.target = 45
            store.saveHabit(h)
            h = store.habits.item(h.id)!
            XCTAssertEqual(h.targetHistory.count, 2)
            XCTAssertEqual(h.target(on: TestEnv.day("2026-11-15")), 30)
            XCTAssertEqual(h.target(on: TestEnv.day("2026-12-06")), 45)
        }
    }

    func testSeedingIsIdempotentAndSampleDataRemovable() throws {
        try onMain {
            let (store, _) = try makeStore()
            Seeder.seedBaseConfiguration(store)
            Seeder.seedHabits(store)
            Seeder.seedBooks(store)
            let counts = EntityKind.allCases.map { store.count(of: $0) }
            Seeder.seedBaseConfiguration(store)
            Seeder.seedHabits(store)
            Seeder.seedBooks(store)
            XCTAssertEqual(counts, EntityKind.allCases.map { store.count(of: $0) })
            XCTAssertEqual(store.habits.items.count, 12)
            XCTAssertEqual(store.books.items.count, 23)
            XCTAssertTrue(store.books.items.allSatisfy { $0.isbn.isEmpty && $0.pageCount == nil && $0.year == nil }, "no invented metadata")
            XCTAssertEqual(store.traits.items.count, 20)
            XCTAssertEqual(store.settings.notification(.morning).hour, 7)
            XCTAssertEqual(store.settings.notification(.evening).hour, 21)

            Seeder.importSampleData(store)
            XCTAssertFalse(store.settings.sampleRecordIDs.isEmpty)
            XCTAssertGreaterThan(store.goals.items.count, 0)
            store.removeSampleData()
            XCTAssertEqual(store.goals.items.count, 0)
            XCTAssertEqual(store.habitLogs.items.count, 0)
            XCTAssertEqual(store.habits.items.count, 12, "user data stays")
            XCTAssertTrue(store.settings.sampleRecordIDs.isEmpty)
        }
    }

    func testKnowledgeReviewScheduling() throws {
        try onMain {
            let (store, clock) = try makeStore()
            var k = KnowledgeEntry(); k.title = "Idee"; k.reviewInterval = .week; k.tags = [" Strategie ", "Strategie", ""]
            store.saveKnowledge(k)
            k = store.knowledge.item(k.id)!
            XCTAssertEqual(k.tags, ["Strategie"])
            XCTAssertEqual(k.nextReviewDay, store.today.adding(days: 7))
            XCTAssertTrue(store.knowledgeDue(on: store.today).isEmpty)
            clock.now = TestEnv.date("2026-12-08")
            XCTAssertEqual(store.knowledgeDue(on: store.today).count, 1)
            store.markKnowledgeReviewed(k)
            XCTAssertEqual(store.knowledge.item(k.id)?.nextReviewDay, TestEnv.day("2026-12-15"))
        }
    }

    func testProgrammePauseAndPhases() throws {
        try onMain {
            let (store, clock) = try makeStore()
            store.startProgramme(on: TestEnv.day("2026-11-01"))
            var state = ProgrammeEngine.state(store.activeProgramme!, today: store.today)
            XCTAssertEqual(state.day, 30)
            XCTAssertEqual(state.phase, .foundation)
            store.pauseProgramme()
            clock.now = TestEnv.date("2026-12-10")
            state = ProgrammeEngine.state(store.activeProgramme!, today: store.today)
            XCTAssertEqual(state.day, 30, "paused days do not advance the programme")
            store.resumeProgramme()
            clock.now = TestEnv.date("2026-12-11")
            state = ProgrammeEngine.state(store.activeProgramme!, today: store.today)
            XCTAssertEqual(state.day, 31)
            XCTAssertEqual(state.phase, .expansion)
            store.toggleProgrammeTask("w01.t1")
            XCTAssertEqual(store.activeProgramme?.completedTaskKeys, ["w01.t1"])
            XCTAssertEqual(ProgrammeCatalog.tasks.count, 39)
            XCTAssertEqual(Set(ProgrammeCatalog.tasks.map(\.key)).count, 39)
        }
    }
}
