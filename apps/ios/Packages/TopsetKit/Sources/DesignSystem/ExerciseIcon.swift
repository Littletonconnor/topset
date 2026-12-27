import SwiftUI
import os

/// The drawing for an exercise: 236 drawings cover the whole catalog, each a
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

    /// Reads which drawing each exercise uses and where its feet are now, on a
    /// background task, so the first picture never waits for the files.
    public static func warm() {
        Task.detached(priority: .userInitiated) {
            _ = ExerciseIconMap.drawings.count
            _ = DrawingFeet.lowest.count
        }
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
    private nonisolated static let log = Logger(subsystem: "app.topset.Topset", category: "design-system")
    /// The bundle that holds `ExerciseIcons.xcassets` and the map.
    static let bundle = Bundle.module
    fileprivate nonisolated static let drawings: [String: String] = read("ExerciseIconMap")
    /// The lifter's own exercises, registered at launch and as they are made.
    fileprivate static var registered: [String: String] = [:]

    /// Every drawing the catalog uses, plus the fallback.
    static let allDrawings = Set(drawings.values).union(["other"])

    /// A catalog exercise's drawing, one of the lifter's own, or a drawing by its own name.
    static func drawing(for exerciseID: String) -> String {
        drawings[exerciseID] ?? registered[exerciseID] ?? (allDrawings.contains(exerciseID) ? exerciseID : "other")
    }

    /// One of the drawings' tables in the bundle; empty, with a fault in the log, when it can't be read.
    nonisolated static func read<Value: Decodable>(_ name: String) -> [String: Value] {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
            log.fault("\(name, privacy: .public).json is missing from the DesignSystem bundle")
            return [:]
        }
        do {
            return try JSONDecoder().decode([String: Value].self, from: Data(contentsOf: url))
        } catch {
            log.fault(
                "\(name, privacy: .public).json did not decode: \(error.localizedDescription, privacy: .public)")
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
