import DesignSystem
import Foundation
import Store
import SwiftUI

/// "Stronger than in October" at the top of History, over the lifter doing
/// the lift that moved most. It opens that lift.
struct StrengthAnswerCard: View {
    let answer: StrengthAnswer

    var body: some View {
        let name = Catalog.exercise(answer.exerciseID)?.name ?? answer.exerciseID
        SceneCard(
            answer.exerciseID, title: Text(verbatim: answer.title), detail: Text(verbatim: answer.detail(name: name)),
            size: .strip
        )
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows \(name)")
    }
}
