import DesignSystem
import Store
import SwiftUI
import Training

/// A lift on max day, once it is warmed up: the attempts so far, the one to do
/// now big enough to load the bar from, and what a good one makes the next.
struct AttemptSets: View {
    let exercise: WorkoutExercise
    /// The lift as the max day keeps it: the weights missed.
    let lift: MaxDayRun.Lift
    let actions: LiftPage.Actions

    /// An attempt already done.
    struct Done: Equatable {
        let loadLb: Double
        let isMade: Bool
        let rpe: Double?
        /// The logged set; nil for a miss, which is no set.
        let setID: String?
    }

    /// The attempts in the order they were done. A miss comes after every
    /// lighter one made, and before the same weight made.
    static func done(_ sets: [WorkoutSet], missed: [Double]) -> [Done] {
        let made = sets.filter { $0.type.isWork && $0.isLogged }.map {
            Done(loadLb: $0.loadLb ?? 0, isMade: true, rpe: $0.rpe, setID: $0.id)
        }
        let misses = missed.map { Done(loadLb: $0, isMade: false, rpe: nil, setID: nil) }
        return (misses + made).enumerated()
            .sorted { ($0.element.loadLb, $0.offset) < ($1.element.loadLb, $1.offset) }.map(\.element)
    }

    var body: some View {
        let sets = exercise.orderedSets
        let done = Self.done(sets, missed: lift.missed)
        let toCome = sets.filter { $0.type.isWork && !$0.isLogged }
        VStack(alignment: .leading, spacing: Space.s3) {
            if actions.typing == nil {
                LiftPicture(
                    set: toCome.first ?? sets.last, gym: actions.gym, isBest: actions.newBestBand == exercise.id)
            }
            ForEach(Array(done.enumerated()), id: \.offset) { index, attempt in
                row(index + 1, attempt, set: sets.first { $0.id == attempt.setID })
            }
            if let now = toCome.first {
                card(now, number: done.count + 1)
                if let advice = Self.advice(lift, done: done) {
                    Text(verbatim: advice).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Space.s1)
                }
                ForEach(Array(toCome.dropFirst().enumerated()), id: \.element.id) { index, set in
                    line(
                        done.count + index + 2, loadText(set.loadLb ?? 0),
                        String(localized: "If \(loadText(toCome[index].loadLb ?? 0)) goes well"), ink: Palette.ink2)
                }
            }
        }
        .motion(.layout, value: done)
    }

    /// Before a bench max: someone to help, or bars to catch it. After a miss: rest, and that stopping is fine.
    static func advice(_ lift: MaxDayRun.Lift, done: [Done]) -> String? {
        guard done.last?.isMade == false else {
            return lift.kind == .bench && done.isEmpty
                ? String(localized: "Have a spotter, or set the safety bars first.") : nil
        }
        let rest = String(localized: "Rest 5 minutes and set the safety bars first.")
        guard let best = done.last(where: \.isMade) else { return rest }
        return rest + " " + String(localized: "Or stop here: \(loadText(best.loadLb)) counts.")
    }

    private func row(_ number: Int, _ attempt: Done, set: WorkoutSet?) -> some View {
        let left = attempt.rpe.map { RPE.repsInReserve($0) }
        let said =
            if !attempt.isMade {
                String(localized: "Missed")
            } else if let left {
                left >= 2 ? String(localized: "Got it, 2 left") : String(localized: "Got it, \(decimalText(left)) left")
            } else {
                String(localized: "Got it")
            }
        return Group {
            if let set {
                line(number, loadText(attempt.loadLb), said, ink: Palette.ink)
                    .contentShape(.rect)
                    .contextMenu { actions.sets.menu(set) }
            } else {
                line(number, loadText(attempt.loadLb), said, ink: Palette.ink)
            }
        }
    }

    private func line(_ number: Int, _ load: String, _ detail: String, ink: Color) -> some View {
        HStack(spacing: Space.s3) {
            SetBadge(label: String(number))
            Text(verbatim: load).font(.topsetHeadline).monospacedDigit().foregroundStyle(ink)
            Spacer(minLength: Space.s2)
            Text(verbatim: detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, Space.s1)
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }

    private func card(_ set: WorkoutSet, number: Int) -> some View {
        let typed = actions.typing.flatMap { $0.set.id == set.id ? $0.entry.display(.weight) : nil }
        let shown = typed ?? loadText(set.loadLb ?? 0)
        return Button {
            actions.sets.edit(set, .weight)
        } label: {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Attempt \(number)").font(.topsetHeadline).foregroundStyle(Palette.ink)
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Text(verbatim: shown.isEmpty ? "–" : shown).numberStyle(.xl).foregroundStyle(Palette.ink)
                        .contentTransition(.numericText())
                        .motion(.number, value: shown)
                    Text(verbatim: WeightUnit.current.symbol).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                }
                if let plates = actions.plates(set) {
                    Text(verbatim: plates).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .id(set.id)
        .accessibilityHint(Text("Type to change"))
    }
}
