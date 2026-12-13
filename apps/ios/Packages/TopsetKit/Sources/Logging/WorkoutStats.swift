import DesignSystem
import Store
import SwiftUI

/// The line over the exercises: how long, how many sets, which lift, and
/// about how long is left. Only what tells you how far along you are; no
/// volume, no calories.
struct WorkoutStats: View {
    let startedAt: Date
    let progress: WorkoutProgress
    let minutesLeft: Int?

    var body: some View {
        HStack(alignment: .top, spacing: Space.s6) {
            stat("Duration") {
                Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
            }
            stat("Sets") {
                Text(verbatim: "\(progress.loggedCount) of \(progress.totalCount)")
            }
            if let lift = progress.liftNumber {
                stat("Lift") {
                    Text(verbatim: "\(lift) of \(progress.entries.count)")
                }
            }
            if let minutesLeft {
                stat("Left") {
                    Text(verbatim: "~\(minutesLeft) min")
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private func stat(_ title: LocalizedStringKey, @ViewBuilder value: () -> Text) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            value().font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
        }
    }
}
