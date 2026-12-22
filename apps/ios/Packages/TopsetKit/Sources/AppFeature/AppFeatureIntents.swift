import Activities
import AppIntents

/// The intents the app runs, for the app target's own `AppIntentsPackage`:
/// the Live Activity's Log set button, and what Siri and the controls run.
public struct AppFeatureIntents: AppIntentsPackage {
    public static var includedPackages: [any AppIntentsPackage.Type] { [ActivitiesIntents.self] }
}
