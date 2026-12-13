import SwiftUI
import os

/// The pictogram for an exercise: 77 drawings plus a fallback, and every
/// catalog exercise mapped to one. Each drawing is two template images: the
/// lifter in ink, with the far limbs lighter by their own alpha, and the kit
/// (bar, plates, bench, cable) in blue, so the lift reads at a glance. The
/// drawing fills its square with no tile behind it.
public struct ExerciseIcon: View {
    public enum Style {
        /// Ink lifter, blue kit: lists, cards and history.
        case plain
        /// All blue: the exercise being logged now.
        case current
    }

    private let exerciseID: String
    private let size: CGFloat
    private let style: Style

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - size: the drawing's square side in points; never below 20.
    public init(_ exerciseID: String, size: CGFloat = 48, style: Style = .plain) {
        self.exerciseID = exerciseID
        self.size = max(size, 20)
        self.style = style
    }

    /// Draws an exercise the catalog lacks, such as one the lifter made, with
    /// one of the existing drawings ("back-squat").
    public static func register(drawing: String, for exerciseID: String) {
        ExerciseIconMap.registered[exerciseID] = drawing
    }

    public var body: some View {
        let drawing = ExerciseIconMap.drawing(for: exerciseID)
        ZStack {
            layer("exercise-\(drawing)")
                .foregroundStyle(style == .current ? Palette.accentText : Palette.ink)
            layer("exercise-\(drawing)-kit")
                .foregroundStyle(style == .current ? Palette.accentText.opacity(0.55) : Palette.accentText)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func layer(_ name: String) -> some View {
        Image(name, bundle: .module)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
    }
}

/// Which drawing each catalog exercise uses, from the design system's export.
enum ExerciseIconMap {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "design-system")
    private static let drawings: [String: String] = load()
    /// The lifter's own exercises, registered at launch and as they are made.
    static var registered: [String: String] = [:]

    static func drawing(for exerciseID: String) -> String {
        drawings[exerciseID] ?? registered[exerciseID] ?? "other"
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
        ExerciseIcon("barbell-back-squat", style: .current)
        ExerciseIcon("unknown-exercise", size: 24)
    }
    .padding()
    .background(Palette.bg)
}
