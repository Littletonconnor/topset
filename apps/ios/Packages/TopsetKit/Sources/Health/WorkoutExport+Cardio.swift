import HealthKit
import Training

/// Health's workout type and distance type for each kind of cardio.
extension WorkoutExport {
    static func activityType(_ kind: CardioKind) -> HKWorkoutActivityType {
        switch kind {
        case .running: .running
        case .walking: .walking
        case .hiking: .hiking
        case .cycling: .cycling
        case .rowing: .rowing
        case .elliptical: .elliptical
        case .swimming: .swimming
        case .skiing: .crossCountrySkiing
        case .stairs: .stairClimbing
        case .jumpRope: .jumpRope
        case .intervals: .highIntensityIntervalTraining
        case .dance: .cardioDance
        case .boxing: .boxing
        case .other: .mixedCardio
        }
    }

    /// Nil for cardio Health keeps no distance for.
    static func distanceType(_ kind: CardioKind) -> HKQuantityType? {
        switch kind {
        case .running, .walking, .hiking: HKQuantityType(.distanceWalkingRunning)
        case .cycling: HKQuantityType(.distanceCycling)
        case .rowing: HKQuantityType(.distanceRowing)
        case .swimming: HKQuantityType(.distanceSwimming)
        case .skiing: HKQuantityType(.distanceCrossCountrySkiing)
        case .elliptical, .stairs, .jumpRope, .intervals, .dance, .boxing, .other: nil
        }
    }

    /// Every distance type a cardio workout may write.
    static var distanceTypes: Set<HKSampleType> {
        Set(CardioKind.allCases.compactMap { distanceType($0) })
    }
}
