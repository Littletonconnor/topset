import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

extension DayEditorScreen {
    /// The day's first lift and how much is in it and how long it takes, changing as you edit.
    func scene(_ day: ProgramDay) -> some View {
        SceneSection(
            SceneCard(
                day.prescriptions.first?.exerciseID ?? draft.goal.liftID,
                title: Text("^[\(day.prescriptions.count) exercise](inflect: true)"),
                detail: day.prescriptions.isEmpty
                    ? Text("Add the first one below")
                    : Text(
                        "^[\(PlanText.sets(in: day)) set](inflect: true) · ~\(PlanText.minutes(day, defaultRest: rest)) min"
                    ),
                size: .strip))
    }

    /// Shown when the day was taken out from under its open editor.
    var removed: some View {
        EmptyPage(
            "front-rack-carry", title: Text("This day is off the plan"),
            detail: Text("Go back to edit your other days."))
    }

    /// What already changed about this day, this week only.
    @ViewBuilder
    var weekSection: some View {
        if let changes = weekChanges, !changes.isEmpty {
            Section(label: "This week only") {
                ForEach(changes, id: \.self) { Text(verbatim: $0).font(.topsetFootnote) }
                    .listRowBackground(Palette.surface1)
            }
        }
    }
}
