import AppFeature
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
