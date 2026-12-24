import Foundation

/// Something the lifter wears or records with, and how its own app is told to
/// save to Apple Health. The paths are the ones each maker's help page gives.
nonisolated enum Wearable: String, CaseIterable, Identifiable {
    case appleWatch
    case fitbit
    case garmin
    case whoop
    case oura
    case strava
    case peloton
    case other

    nonisolated struct Step: Equatable {
        let title: LocalizedStringResource
        let detail: LocalizedStringResource
    }

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .appleWatch: "Apple Watch"
        case .fitbit: "Fitbit"
        case .garmin: "Garmin"
        case .whoop: "Whoop"
        case .oura: "Oura"
        case .strava: "Strava"
        case .peloton: "Peloton"
        case .other: "Something else"
        }
    }

    /// What to do, in order. The last says how the lifter knows it worked.
    var steps: [Step] {
        switch self {
        case .appleWatch:
            [
                Step(title: "Start a workout on your watch", detail: "In the Workout app, pick what you're doing."),
                Step(title: "Finish it", detail: "Then open Topset to see it."),
            ]
        case .fitbit:
            [
                Step(title: "Open Google Health", detail: "The app your Fitbit uses."),
                Step(title: "Tap Connections", detail: "Then Apps and services, then Apple Health."),
                Step(title: "Turn on all categories", detail: Self.done),
            ]
        case .garmin:
            [
                Step(title: "Open Garmin Connect", detail: "Tap More, then Settings."),
                Step(title: "Tap Connected Apps", detail: "Then Apple Health, then Connect."),
                Step(title: "Turn on all categories", detail: Self.done),
            ]
        case .whoop:
            [
                Step(title: "Open Whoop", detail: "Tap More, then App Settings."),
                Step(title: "Tap Integrations", detail: "Then Apple Health, then Connect."),
                Step(title: "Turn on all categories", detail: Self.done),
            ]
        case .oura:
            [
                Step(title: "Open Oura", detail: "Tap the menu at the top left, then Settings."),
                Step(title: "Tap Data sharing", detail: "Then Apple Health."),
                Step(title: "Turn on all categories", detail: Self.done),
            ]
        case .strava:
            [
                Step(title: "Open Strava", detail: "Tap Settings, then Manage Apps and Devices."),
                Step(title: "Tap Health", detail: "Then Send to Health."),
                Step(title: "Turn on all categories", detail: Self.done),
            ]
        case .peloton, .other:
            [
                Step(
                    title: self == .peloton ? "Open Peloton" : "Open the app it uses", detail: "Go to its settings."),
                Step(title: "Find Apple Health", detail: "Look in Connected apps or Integrations."),
                Step(title: "Turn on all categories", detail: Self.done),
            ]
        }
    }

    private static let done: LocalizedStringResource = "Your next workout shows up in Topset."
}
