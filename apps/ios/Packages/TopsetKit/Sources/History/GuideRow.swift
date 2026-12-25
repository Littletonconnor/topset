import DesignSystem
import Store
import SwiftUI

/// "How to do it", which opens the cues for a lift or a machine. Nothing on
/// one the lifter made.
struct GuideRow: View {
    let exerciseID: String
    var isLast = true
    @State private var isOpen = false

    var body: some View {
        if LiftGuide.of(exerciseID) != nil {
            LinkRow(title: String(localized: "How to do it"), isLast: isLast) { isOpen = true }
                .sheet(isPresented: $isOpen) {
                    if let exercise = Catalog.exercise(exerciseID) {
                        LiftGuideSheet(
                            exerciseID: exercise.id, name: exercise.name, muscles: exercise.muscles,
                            helpers: exercise.helperMuscles)
                    }
                }
        }
    }
}
