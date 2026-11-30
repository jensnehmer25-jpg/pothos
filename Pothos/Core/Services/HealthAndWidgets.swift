import Foundation
import HealthKit
import PothosKit
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Optional, read-only Apple Health import (workouts, body mass, sleep).
/// Requires the HealthKit capability (see CAPABILITIES.md). Without it the
/// app works normally and this service reports a clear message.
@MainActor
enum HealthService {
    struct ImportResult {
        var workouts = 0
        var bodyLogs = 0
    }

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private static let healthStore = HKHealthStore()

    static func importLast(days: Int, into store: PothosStore) async throws -> ImportResult {
        guard isAvailable else {
            throw NSError(domain: "Pothos", code: 1, userInfo: [NSLocalizedDescriptionKey: String(localized: "Apple Health ist auf diesem Gerät nicht verfügbar.")])
        }
        let workoutType = HKObjectType.workoutType()
        let bodyMass = HKQuantityType(.bodyMass)
        let sleep = HKCategoryType(.sleepAnalysis)
        do {
            try await healthStore.requestAuthorization(toShare: [], read: [workoutType, bodyMass, sleep])
        } catch {
            throw NSError(domain: "Pothos", code: 2, userInfo: [NSLocalizedDescriptionKey:
                String(localized: "Zugriff auf Apple Health nicht möglich. Ist die HealthKit-Capability aktiviert? (\(error.localizedDescription))")])
        }
        let start = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())
        var result = ImportResult()

        let workouts = try await samples(type: workoutType, predicate: predicate).compactMap { $0 as? HKWorkout }
        let existing = Set(store.workouts.items.compactMap(\.externalID))
        for w in workouts where !existing.contains(w.uuid.uuidString) {
            var item = Workout()
            item.day = LocalDay(w.startDate)
            item.kind = kind(for: w.workoutActivityType)
            item.minutes = Int((w.duration / 60).rounded())
            if let km = w.totalDistance?.doubleValue(for: .meterUnit(with: .kilo)), km > 0 { item.distanceKm = (km * 100).rounded() / 100 }
            item.source = "health"
            item.externalID = w.uuid.uuidString
            store.save(item)
            result.workouts += 1
        }

        var weights: [LocalDay: Double] = [:]
        for s in try await samples(type: bodyMass, predicate: predicate).compactMap({ $0 as? HKQuantitySample }) {
            weights[LocalDay(s.startDate)] = s.quantity.doubleValue(for: .gramUnit(with: .kilo))
        }
        var sleepHours: [LocalDay: Double] = [:]
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        for s in try await samples(type: sleep, predicate: predicate).compactMap({ $0 as? HKCategorySample }) where asleep.contains(s.value) {
            // Attribute sleep to the day the sleep ended (wake-up day).
            sleepHours[LocalDay(s.endDate), default: 0] += s.endDate.timeIntervalSince(s.startDate) / 3600
        }
        for day in Set(weights.keys).union(sleepHours.keys) {
            var log = store.bodyLogs.items.first { $0.day == day } ?? {
                var b = BodyLog()
                b.day = day
                b.source = "health"
                return b
            }()
            if let w = weights[day] { log.weightKg = (w * 10).rounded() / 10 }
            if let h = sleepHours[day] { log.sleepHours = (h * 10).rounded() / 10 }
            store.save(log)
            result.bodyLogs += 1
        }
        return result
    }

    private static func samples(type: HKSampleType, predicate: NSPredicate) async throws -> [HKSample] {
        try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit,
                                      sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]) { _, samples, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume(returning: samples ?? []) }
            }
            healthStore.execute(query)
        }
    }

    private static func kind(for type: HKWorkoutActivityType) -> WorkoutKind {
        switch type {
        case .traditionalStrengthTraining, .functionalStrengthTraining, .coreTraining: return .strength
        case .running: return .running
        case .rowing: return .rowing
        case .swimming: return .swimming
        case .cycling: return .cycling
        case .yoga, .flexibility, .pilates, .mindAndBody: return .mobility
        case .walking, .hiking, .elliptical, .stairClimbing, .highIntensityIntervalTraining, .crossTraining: return .endurance
        default: return .other
        }
    }
}

/// Publishes a privacy-reduced snapshot for widgets via an App Group.
/// If App Groups are unavailable (e.g. free Personal Team), this is a no-op.
enum WidgetBridge {
    /// App Group identifier: "group." + the app's bundle identifier.
    static var appGroupID: String {
        let bundle = Bundle.main.bundleIdentifier ?? "de.example.pothos"
        let base = bundle.hasSuffix(".widgets") ? String(bundle.dropLast(".widgets".count)) : bundle
        return "group." + base
    }

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    @MainActor
    static func publish(store: PothosStore) {
        guard let url = containerURL?.appendingPathComponent(WidgetSnapshot.fileName) else { return }
        let snapshot = WidgetSnapshot.make(store: store)
        guard let data = try? PothosCoding.makeEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
