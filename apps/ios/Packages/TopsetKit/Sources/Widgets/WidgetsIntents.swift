import Activities
import AppIntents

/// Describes the widgets' intents to the system, with the Live Activity's
/// buttons from Activities.
public nonisolated struct WidgetsIntents: AppIntentsPackage {
    public static var includedPackages: [any AppIntentsPackage.Type] { [ActivitiesIntents.self] }
}
