import Contracts
import DesignSystem
import Store
import SwiftUI

/// The buttons of Today's card for each kind of day: its one blue Start, or a
/// tinted one when nothing is planned, and the quieter choices under it. In
/// the card, or held above the tab bar at the accessibility text sizes.
struct TodayActions: View {
    let today: HomeToday
    let hasAI: Bool
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        VStack(spacing: Space.s1) { actions }
    }

    @ViewBuilder
    private var actions: some View {
        switch today {
        case .today(let day, _), .upNext(let day, _, _):
            CardButton(verbatim: "Start \(day.name)", systemImage: "play.fill") { onRoute(.startDay(day)) }
        case .noProgram:
            CardButton("Build a program", systemImage: "list.bullet") { onRoute(.programs) }
            textButtons {
                Button("Empty workout", systemImage: "plus") { onRoute(.startWorkout) }
                if hasAI { Button("Ask your AI", systemImage: "sparkles") { onRoute(.programs) } }
            }
        case .again(let next):
            CardButton(
                verbatim: next.isNamed ? "Do \(next.day.name) again" : "Do it again",
                Calendar.current.isDateInToday(next.last) ? .tinted : .filled, systemImage: "play.fill"
            ) { onRoute(.doAgain(workoutID: next.workoutID)) }
            textButtons {
                Button("Build a program", systemImage: "list.bullet") { onRoute(.programs) }
                Button("Empty workout", systemImage: "plus") { onRoute(.startWorkout) }
            }
        case .back(let layoff, _):
            CardButton(verbatim: "Pick up at week \(layoff.week)", systemImage: "play.fill") { onRoute(.pickUp) }
            textButtons { Button("Start from week 1") { onRoute(.startFresh) } }
        case .ended:
            CardButton("Start again on Monday", systemImage: "play.fill") { onRoute(.startAgain) }
            textButtons {
                Button("Find my program") { onRoute(.newProgram(.forMe)) }
                Button("Edit first") { onRoute(.newProgram(.copy)) }
                Button("Write a new one") { onRoute(.newProgram(.build)) }
                if hasAI { Button("Ask your AI", systemImage: "sparkles") { onRoute(.newProgram(.ask)) } }
            }
        case .startsLater(let day, _):
            CardButton(verbatim: "Start \(day.name) now", .tinted, systemImage: "play.fill") { onRoute(.startDay(day)) }
        case .done(_, _, let next?), .weekDone(_, let next?):
            CardButton(verbatim: "Start \(next.day.name) now", .tinted, systemImage: "play.fill") {
                onRoute(.startDay(next.day))
            }
        case .rest, .done, .weekDone:
            CardButton("Train anyway", .tinted, systemImage: "play.fill") { onRoute(.startWorkout) }
        case .off(let day, let change, _):
            if case .moved = change.kind {
                CardButton(verbatim: "Start \(day.name) now", .tinted, systemImage: "play.fill") {
                    onRoute(.startDay(day))
                }
            } else {
                CardButton("Train anyway", .tinted, systemImage: "play.fill") { onRoute(.startWorkout) }
            }
        }
    }
}

extension TodayActions {
    /// The quieter choices under the card's one blue button, side by side.
    fileprivate func textButtons(@ViewBuilder _ buttons: () -> some View) -> some View {
        HStack(spacing: Space.s5) { buttons() }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(Palette.accentText)
            .buttonStyle(.plain)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .padding(.top, Space.s1)
    }
}
