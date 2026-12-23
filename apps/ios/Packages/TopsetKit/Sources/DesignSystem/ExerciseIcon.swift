import SwiftUI
import os

/// The drawing for an exercise: 138 drawings cover the whole catalog, each a
/// side-view lifter in grey with the muscles the lift works in blue and the
/// equipment in dark grey. Each has a light and a dark version; the thin cut
/// lines between body parts are transparent, so they show the surface behind.
/// The drawing fills its square with no tile behind it.
public struct ExerciseIcon: View {
    private let exerciseID: String
    private let size: CGFloat

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - size: the drawing's square side in points; never below 20.
    public init(_ exerciseID: String, size: CGFloat = 48) {
        self.exerciseID = exerciseID
        self.size = max(size, 20)
    }

    /// Draws an exercise the catalog lacks, such as one the lifter made, with
    /// one of the existing drawings ("back-squat").
    public static func register(drawing: String, for exerciseID: String) {
        ExerciseIconMap.registered[exerciseID] = drawing
    }

    public var body: some View {
        Image("exercise-\(ExerciseIconMap.drawing(for: exerciseID))", bundle: .module)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Which drawing each catalog exercise uses, from the design system's export.
enum ExerciseIconMap {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "design-system")
    /// The bundle that holds `ExerciseIcons.xcassets` and the map.
    static let bundle = Bundle.module
    private static let drawings: [String: String] = load()
    /// The lifter's own exercises, registered at launch and as they are made.
    static var registered: [String: String] = [:]

    /// Every drawing the catalog uses, plus the fallback.
    static let allDrawings = Set(drawings.values).union(["other"])

    /// A catalog exercise's drawing, one of the lifter's own, or a drawing by its own name.
    static func drawing(for exerciseID: String) -> String {
        drawings[exerciseID] ?? registered[exerciseID] ?? (allDrawings.contains(exerciseID) ? exerciseID : "other")
    }

    private static func load() -> [String: String] {
        guard let url = Bundle.module.url(forResource: "ExerciseIconMap", withExtension: "json") else {
            log.fault("ExerciseIconMap.json is missing from the DesignSystem bundle")
            return [:]
        }
        do {
            return try JSONDecoder().decode([String: String].self, from: Data(contentsOf: url))
        } catch {
            log.fault("ExerciseIconMap.json did not decode: \(error.localizedDescription, privacy: .public)")
            return [:]
        }
    }
}

#Preview {
    HStack {
        ExerciseIcon("barbell-bench-press")
        ExerciseIcon("back-squat")
        ExerciseIcon("unknown-exercise", size: 24)
    }
    .padding()
    .background(Palette.bg)
}
