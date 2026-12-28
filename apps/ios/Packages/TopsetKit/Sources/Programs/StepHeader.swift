import DesignSystem
import SwiftUI

/// A builder step's title over the lifter, with "Step 1 of 3" under it.
struct StepHeader: View {
    let step: Int
    let title: LocalizedStringKey
    /// The program's first lift, or its goal's before it has one.
    let lift: String

    var body: some View {
        SceneCard(lift, title: Text(title), detail: Text("Step \(step) of 3"))
            .padding(.bottom, Space.s2)
            .listRowInsets(EdgeInsets())
    }
}
