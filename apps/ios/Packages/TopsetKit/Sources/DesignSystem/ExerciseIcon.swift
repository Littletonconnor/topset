import SwiftUI
import os

/// The pictogram for an exercise: 76 drawings plus a fallback, and every
/// catalog exercise mapped to one. Drawn as template images, so they take the
/// foreground colour; far limbs and equipment are lighter by their own alpha.
public struct ExerciseIcon: View {
    public enum Style {
        /// The bare figure, for inline use at 20–24 pt.
        case plain
        /// On a rounded surface-2 tile, for lists.
        case tile
        /// On a volt tile, for the exercise being logged now.
        case current
    }

    private let exerciseID: String
    private let size: CGFloat
    private let style: Style

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - size: the tile's side in points; never below 20.
    public init(_ exerciseID: String, size: CGFloat = 48, style: Style = .tile) {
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
        switch style {
        case .plain:
            figure(side: size)
        case .tile, .current:
            figure(side: size * 0.78)
                .foregroundStyle(style == .current ? Palette.onAccent : Palette.ink)
                .frame(width: size, height: size)
                .background(style == .current ? Palette.accent : Palette.surface2, in: .rect(cornerRadius: Radius.sm))
        }
    }

    private func figure(side: CGFloat) -> some View {
        Image("exercise-\(ExerciseIconMap.drawing(for: exerciseID))", bundle: .module)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .accessibilityHidden(true)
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
        ExerciseIcon("unknown-exercise", size: 24, style: .plain)
    }
    .padding()
    .background(Palette.bg)
}
