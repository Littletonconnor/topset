import DesignSystem
import HistoryFiles
import Store
import SwiftUI

/// A file that brought nothing in: what to do next, or that every workout in
/// it is here already.
public struct ImportStoppedScreen: View {
    private let arrival: HistoryImporter.Arrival
    private let onDone: () -> Void

    public init(_ arrival: HistoryImporter.Arrival, onDone: @escaping () -> Void) {
        self.arrival = arrival
        self.onDone = onDone
    }

    public var body: some View {
        ScrollView {
            SceneCard("step-up", title: Text(Self.title(arrival)), detail: Text(Self.detail(arrival)))
                .padding(.horizontal, Space.s4)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Done", action: onDone)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    static func title(_ arrival: HistoryImporter.Arrival) -> LocalizedStringResource {
        switch arrival {
        case .added(let added) where added.workouts == 1: "1 workout added"
        case .added(let added): "\(added.workouts) workouts added"
        case .alreadyHere: "Already in Topset"
        case .notWorkouts(.noWorkoutSheet): "Export your workout log"
        case .notWorkouts(.empty), .notWorkouts(.unknownFormat): "Choose a workout export"
        case .noSetsInPictures: "Show every set"
        case .unopened: "Export it once more"
        }
    }

    /// What to do next, without blame: which file to export, and from where.
    static func detail(_ arrival: HistoryImporter.Arrival) -> LocalizedStringResource {
        switch arrival {
        case .added: "They're in History."
        case .alreadyHere(_, .pictures): "The workouts in these screenshots are in your History."
        case .alreadyHere(1, let source): "The workout in this \(source.title) file is in your History."
        case .alreadyHere(let workouts, let source):
            "All \(workouts) workouts in this \(source.title) file are in your History."
        case .notWorkouts(.noWorkoutSheet):
            "This spreadsheet holds other data. In MacroFactor, choose More, Data Export, Granular Export, then Workout Log."
        case .notWorkouts(.empty): "Export again once your old app has a workout logged in it."
        case .notWorkouts(.unknownFormat):
            "Topset reads workout exports from MacroFactor, Strong, Hevy and Fitbod, and any CSV or Excel file with a row for each set."
        case .noSetsInPictures:
            "Open each workout so its weights and reps show, then take the screenshot."
        case .unopened: "Then share it to Topset from your old app."
        }
    }
}

#Preview {
    NavigationStack { ImportStoppedScreen(.notWorkouts(.noWorkoutSheet)) {} }
}
