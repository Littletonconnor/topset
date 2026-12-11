import AppFeature
import AppIntents
import SwiftUI

/// The entry point. All app code lives in `Packages/TopsetKit`.
@main
struct TopsetApp: App {
    // Built once, because it opens the database.
    private let scene = AppScene()

    var body: some Scene {
        scene
    }
}

/// Tells the system about the intents declared in the package, such as the
/// Live Activity's Log set button, which runs in this app's process.
struct TopsetIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [AppFeatureIntents.self] }
}
