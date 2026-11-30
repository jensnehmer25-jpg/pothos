import XCTest
import SwiftData
import UserNotifications
@testable import Pothos
import PothosKit

/// App-level tests (run on iOS simulator / device via Xcode).
/// Platform-independent logic is tested in PothosKit (swift test).
@MainActor
final class PothosAppTests: XCTestCase {

    func testSwiftDataBackendRoundTripAndRestart() throws {
        let container = try SwiftDataBackend.makeContainer(inMemory: true)
        do {
            let store = try PothosStore(backend: SwiftDataBackend(container: container))
            store.autoFlush = false
            Seeder.seedBaseConfiguration(store)
            var goal = Goal()
            goal.title = "Strategische Führung"
            store.saveGoal(goal)
            let habit = Habit()
            store.saveHabit(habit)
            store.setHabitValue(habit, day: store.today, value: 1)
            store.setHabitValue(habit, day: store.today, value: 1)
            store.flush()
            XCTAssertNil(store.lastSaveError)
        }
        // "Restart": a new backend + store on the same container.
        let reloaded = try PothosStore(backend: SwiftDataBackend(container: container))
        XCTAssertEqual(reloaded.goals.items.first?.title, "Strategische Führung")
        XCTAssertEqual(reloaded.habitLogs.items.count, 1, "no duplicate habit logs")
        XCTAssertEqual(reloaded.lifeAreas.items.count, 10)
    }

    func testSwiftDataReplaceAllForRestore() throws {
        let container = try SwiftDataBackend.makeContainer(inMemory: true)
        let backend = SwiftDataBackend(container: container)
        let store = try PothosStore(backend: backend)
        store.autoFlush = false
        Seeder.seedBaseConfiguration(store)
        store.flush()
        let records = try store.allRecords()
        try store.importRecords(Array(records.prefix(5)), mode: .replace)
        XCTAssertEqual(try backend.loadAll().count, 5)
    }

    func testNotificationTriggersUseLocalCalendarComponents() {
        let daily = NotificationService.trigger(for: .daily(hour: 7, minute: 0))
        XCTAssertTrue(daily.repeats)
        XCTAssertEqual(daily.dateComponents.hour, 7)
        let weekly = NotificationService.trigger(for: .weekly(isoWeekday: 7, hour: 18, minute: 0))
        XCTAssertEqual(weekly.dateComponents.weekday, 1, "Sunday in Apple's calendar")
        let once = NotificationService.trigger(for: .once(day: LocalDay(year: 2030, month: 12, day: 31), hour: 18, minute: 30))
        XCTAssertFalse(once.repeats)
        XCTAssertEqual(once.dateComponents.year, 2030)
        XCTAssertNotNil(once.nextTriggerDate())
    }

    func testRouterHandlesDeepLinks() {
        let router = AppRouter()
        router.open(DeepLink.eveningCheckIn.url)
        XCTAssertEqual(router.tab, .today)
        XCTAssertEqual(router.sheet, .evening)
        router.open(DeepLink.review(.weekly))
        XCTAssertEqual(router.tab, .chronicle)
        router.open("https://example.com")
        XCTAssertEqual(router.tab, .chronicle, "foreign URLs are ignored")
    }

    func testISBNNormalisation() {
        XCTAssertEqual(BookSearchService.normalizeISBN("978-3-16-148410-0"), "9783161484100")
        XCTAssertEqual(BookSearchService.normalizeISBN("3-16-148410-x"), "316148410X")
        XCTAssertNil(BookSearchService.normalizeISBN("12345"))
    }

    func testPDFReportIsGenerated() throws {
        let store = try PothosStore(backend: InMemoryBackend())
        Seeder.seedBaseConfiguration(store)
        Seeder.importSampleData(store)
        let data = PDFReportRenderer.annualReport(AnnualReportBuilder.build(store: store, year: store.today.year))
        XCTAssertGreaterThan(data.count, 1000)
        XCTAssertEqual(String(data: data.prefix(4), encoding: .ascii), "%PDF")
    }

    func testBackupFileIsWrittenAndReadable() throws {
        let store = try PothosStore(backend: InMemoryBackend())
        Seeder.seedBaseConfiguration(store)
        let url = try BackupService.makeShareableBackup(store: store, includeMedia: false)
        let inspection = try BackupService.inspect(url: url)
        XCTAssertTrue(inspection.report.invalid.isEmpty)
        XCTAssertEqual(inspection.report.totalValid, try store.allRecords().count)
    }

    func testWidgetAppGroupIdentifier() {
        XCTAssertTrue(WidgetBridge.appGroupID.hasPrefix("group."))
    }
}
