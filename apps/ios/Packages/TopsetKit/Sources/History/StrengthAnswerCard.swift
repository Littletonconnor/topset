import DesignSystem
import Foundation
import Store
import SwiftUI

/// "Stronger than in October" at the top of History, over October's plates and
/// today's on one bar, which tips toward the heavier. It opens the lift that moved most.
struct StrengthAnswerCard: View {
    let answer: StrengthAnswer

    var body: some View {
        let name = Catalog.exercise(answer.exerciseID)?.name ?? answer.exerciseID
        SceneCard(
            heavier: heavier,
            title: Text(verbatim: answer.title), detail: Text(verbatim: answer.detail(name: name))
        )
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows \(name)")
    }

    private var heavier: HeavierSide {
        switch answer.verdict {
        case .stronger: .now
        case .level: .level
        case .lighter: .then
        }
    }
}
