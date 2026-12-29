import DesignSystem
import Store
import SwiftUI
import Training

/// What stands around Today's card: its ⋯, its Start at the largest text sizes, what a
/// new lifter can do next, and the quiet line while workouts come back.
extension HomeScreen {
    /// Today's ⋯. Short on time waits here, so the card ends at its one Start.
    var headerButtons: some View {
        MoreMenu {
            if running.isEmpty, let shortTime { ShortTimeMenu(time: shortTime) }
            Button("Cardio", systemImage: "figure.mixed.cardio") { onRoute(.trackRun) }
        }
    }

    var todayCard: some View {
        TodayCard(
            today: today, note: todayNote, week: data.program.map { (now: $0.week, of: $0.weeks) },
            isEasyWeek: data.program?.isEasy == true, hasAI: !connections.isEmpty, opening: opening,
            short: short.workout, easy: easySets, beat: beat, bar: bar, onRoute: onRoute, foot: pageBottom,
            onStartBelow: { startIsBelow = $0 }
        )
        .zoomSource(HomeRoute.startWorkout.zoomID)
    }

    /// With nothing to start yet, Get set up opens Today. After that Today's card does, so its Start stays in view.
    var starterLeads: Bool { today == .noProgram }

    /// Practice for a beginner, a friend, what they train for, old workouts, the gym and an AI, until a new lifter has settled in.
    @ViewBuilder var starter: some View {
        let rows = StarterRow.shown(
            done: starterDone,
            lifter: .init(
                logged: data.loggedHere, broughtIn: data.workouts > data.loggedHere,
                isNew: athletes.first?.experience == .new,
                basicsAnswered: athletes.first?.basicsAnswered ?? true,
                hasFriends: friendsStates.first?.hasFriends == true,
                hasAI: !connections.isEmpty))
        // Not on the practice Today, nor while a returning lifter's workouts are on their way back: they aren't new.
        if built, running.isEmpty, restoredSoFar == nil, practice == nil, !rows.isEmpty {
            StarterSection(
                rows: rows, name: athletes.first?.displayName ?? "", isPartWay: !practiceTried.isEmpty,
                onRoute: onRoute,
                onDone: { finish($0) },
                onHide: { hide($0) })
        }
    }

    private func finish(_ row: StarterRow) {
        Motion.animate(.layout) { starterDone = StarterRow.adding(row, to: starterDone) }
    }

    /// ✕ on a card: it goes for good, with an Undo.
    private func hide(_ row: StarterRow) {
        finish(row)
        toast = .undo(String(localized: "Hid \(StarterSection.title(row))")) {
            Motion.animate(.layout) { starterDone = StarterRow.removing(row, from: starterDone) }
        }
    }

    /// Start in reach without scrolling past what waits on the lifter, or every lift.
    var pinnedStart: some View {
        // The stack stays while the button comes and goes, so it can slide.
        ZStack {
            if built, running.isEmpty, maxDay?.today(at: now) == nil, timeOff.ask == nil {
                if TodayCard.pinsStart(today, at: typeSize) {
                    TodayActions(
                        today: today, hasAI: !connections.isEmpty, minutes: short.workout?.minutes, easy: easySets,
                        onRoute: onRoute
                    )
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
                } else if TodayCard.holdsStart(today, isBelow: startIsBelow) {
                    heldStart
                }
            }
        }
        .motion(.layout, value: startIsBelow)
    }

    /// Always solid: the lifts scroll under it, and a tint would let them read through.
    private var heldStart: some View {
        let main = TodayActions.main(today, minutes: short.workout?.minutes, easy: easySets)
        return PrimaryButton(main.title, systemImage: main.systemImage, detail: nil) { onRoute(main.route) }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s3)
            .motionTransition(.slide(.bottom))
    }

    /// While a returning lifter's workouts come back from their account.
    func restoringLine(_ count: Int) -> some View {
        Group {
            if count == 0 {
                Label("Restoring your workouts", systemImage: "arrow.down")
            } else {
                Label("Restoring your workouts · \(count) so far", systemImage: "arrow.down")
            }
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s1)
    }
}
