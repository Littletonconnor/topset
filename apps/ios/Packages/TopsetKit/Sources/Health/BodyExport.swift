import Contracts
import Foundation
import HealthKit
import Store

/// Writes the body weight, waist and body fat the lifter types into Topset to
/// Apple Health, and removes one they delete. Each sample carries a sync
/// identifier, the entry's day and measure, and a version from its last
/// change, so Health keeps only the newest value of a day Topset wrote twice.
struct BodyExport {
    let store: HKHealthStore

    /// Health's type, unit and the factor from Topset's value for a measure Health stores.
    static func quantity(_ kind: MetricKind) -> (type: HKQuantityType, unit: HKUnit, factor: Double)? {
        switch kind {
        case .bodyweightLb: (HKQuantityType(.bodyMass), .pound(), 1)
        case .waistIn: (HKQuantityType(.waistCircumference), .inch(), 1)
        case .bodyFatPct: (HKQuantityType(.bodyFatPercentage), .percent(), 0.01)
        default: nil
        }
    }

    static var shareTypes: Set<HKSampleType> {
        Set(BodyLog.healthKinds.compactMap { quantity($0)?.type })
    }

    /// One typed entry as Health takes it, copied off the database row.
    struct Entry: Sendable {
        var kind: MetricKind
        var value: Double
        var measuredAt: Date
        /// The row's external id, Health's sync identifier.
        var id: String
        /// The row's last change, Health's sync version.
        var version: Date
        var deleted: Bool
    }

    /// True when Health has the entry as it stands now: written, replaced or
    /// removed. False when Health refused, so the entry waits for next time.
    func sync(_ entry: Entry) async -> Bool {
        guard let (type, unit, factor) = Self.quantity(entry.kind),
            store.authorizationStatus(for: type) == .sharingAuthorized
        else { return false }
        do {
            if entry.deleted {
                let tagged = HKQuery.predicateForObjects(
                    withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [entry.id])
                _ = try await store.deleteObjects(of: type, predicate: tagged)
            } else {
                let quantity = HKQuantity(unit: unit, doubleValue: entry.value * factor)
                let sample = HKQuantitySample(
                    type: type, quantity: quantity, start: entry.measuredAt, end: entry.measuredAt,
                    metadata: [
                        HKMetadataKeySyncIdentifier: entry.id,
                        HKMetadataKeySyncVersion: Int(entry.version.timeIntervalSince1970 * 1000),
                    ])
                try await store.save(sample)
            }
            return true
        } catch {
            Diagnostics.report(error, area: "health.export-body")
            return false
        }
    }
}
