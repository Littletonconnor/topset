import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Today's card, under the week on Home. Topset owns it: the lifter never
/// moves or removes it, and its one blue button is the page's one action. A
/// day still to do lists its lifts with each one's starting weight, so the
/// lifter sees the workout before starting it. It
/// scrolls with the widgets, so it never covers them. Home leaves it out while
/// a workout runs: the workout bar above the tabs resumes it.
struct TodayCard: View {
    let today: HomeToday
    /// What this week changed about the day, and why: "Lighter day · Claude: Zero sleep".
    var note: String?
    let week: (now: Int, of: Int)?
    let hasAI: Bool
    /// Each lift's next load from the lifter's own sets, for the lineup.
    var loads: [String: Double] = [:]
    /// The set to beat, under its lift in the lineup.
    var beat: TodayLineup.Beat?
    /// Today's finished training, which turns a day done today into its result.
    var done: DoneToday?
    let onRoute: (HomeRoute) -> Void
    /// At the accessibility text sizes See program moves under the eyebrow and lines may wrap.
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let result = doneToday {
            Card(.hero) {
                DoneTodayContent(eyebrow: eyebrowText, title: title, next: detail, done: result, onRoute: onRoute)
            }
        } else {
            Card(.hero) { content }
        }
    }

    /// Today's result, once the day's workout is finished today; nil on any other day.
    var doneToday: DoneToday? {
        guard case .done(_, let on, _) = today, Calendar.current.isDateInToday(on) else { return nil }
        return done
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            let large = typeSize.isAccessibilitySize
            let top =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s2))
            top {
                eyebrow.font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2).lineLimit(large ? 3 : 1)
                if !large { Spacer(minLength: 0) }
                if showsProgramLink {
                    Button {
                        onRoute(.programs)
                    } label: {
                        HStack(spacing: 3) {
                            Text("See program")
                            Image(systemName: "chevron.right").font(.caption.weight(.bold))
                        }
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                    .buttonStyle(.plain)
                    .padding(.vertical, large ? 0 : -Space.s3)
                }
            }
            Text(title).font(.topsetTitle1).foregroundStyle(Palette.ink).lineLimit(large ? 4 : 1).minimumScaleFactor(
                0.8
            )
            .padding(.top, Space.s1)
            noteLine
            if let detail {
                Text(detail).font(isSentence ? .topsetBody : .topsetCallout).foregroundStyle(Palette.ink2)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s1)
            }
            if let lineupDay = today.lineupDay {
                TodayLineup(day: lineupDay, loads: loads, beat: beat).padding(.top, Space.s4)
            }
            buttons.padding(.top, Space.s4)
        }
    }

    /// What this week changed about the day, under its title.
    @ViewBuilder
    private var noteLine: some View {
        if let note = shownNote {
            Label(note, systemImage: "calendar.badge.clock")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
                .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s1)
        }
    }

    private var buttons: some View {
        VStack(spacing: Space.s1) { actions }
    }

    @ViewBuilder
    private var actions: some View {
        switch today {
        case .today(let day, _), .upNext(let day, _, _):
            CardButton(verbatim: "Start \(day.name)", systemImage: "play.fill") { onRoute(.startDay(day)) }
        case .weekDone(_, let next):
            CardButton("Train anyway", .tinted, systemImage: "play.fill") {
                onRoute(next.map { .startDay($0.day) } ?? .startWorkout)
            }
        case .noProgram:
            CardButton("Build a program", systemImage: "list.bullet") { onRoute(.programs) }
            textButtons {
                Button("Empty workout", systemImage: "plus") { onRoute(.startWorkout) }
                Button("Ask your AI", systemImage: "sparkles") { onRoute(hasAI ? .programs : .connectAI) }
            }
        case .ended:
            CardButton("Start again on Monday", systemImage: "play.fill") { onRoute(.startAgain) }
            textButtons {
                Button("Build one for me") { onRoute(.newProgram(.forMe)) }
                Button("Edit it first") { onRoute(.newProgram(.copy)) }
                Button("Write a new one") { onRoute(.newProgram(.build)) }
                if hasAI { Button("Ask your AI", systemImage: "sparkles") { onRoute(.newProgram(.ask)) } }
            }
        case .startsLater(let day, _):
            CardButton(verbatim: "Start \(day.name) now", .tinted, systemImage: "play.fill") { onRoute(.startDay(day)) }
        case .rest, .done:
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

extension TodayCard {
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

/// A day's lifts on Today's card: each one's drawing, name, sets and reps,
/// and the weight it starts at. Five at most; the rest are counted. Under the
/// first lift with a last time, the set to beat: what today is about.
struct TodayLineup: View {
    struct Beat: Equatable {
        let exerciseID: String
        let text: String
    }

    let day: ProgramDay
    let loads: [String: Double]
    var beat: Beat?
    @ScaledMetric(relativeTo: .body) private var drawing: CGFloat = 40

    static let shown = 5

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(day.prescriptions.prefix(Self.shown)) { prescription in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(prescription.exerciseID, size: min(drawing, 56))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: Catalog.name(prescription.exerciseID)).font(.topsetHeadline)
                            .foregroundStyle(Palette.ink).lineLimit(2)
                        Text(verbatim: sets(prescription)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        if let beat, beat.exerciseID == prescription.exerciseID {
                            Text(verbatim: beat.text).font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(Palette.ink)
                        }
                    }
                    Spacer(minLength: Space.s2)
                    if let start = PlanText.start(prescription, lastLb: loads[prescription.exerciseID]),
                        !start.hasPrefix("@")
                    {
                        Text(verbatim: start).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if day.prescriptions.count > Self.shown {
                let more = day.prescriptions.count - Self.shown
                Text(verbatim: more == 1 ? "1 more lift" : "\(more) more lifts").font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
        }
    }

    /// The set to beat, under the first shown lift whose last time has one.
    /// Timed, distance and assisted lifts have none: more there isn't a beat.
    static func beat(_ day: ProgramDay, lastSets: [String: [SetInput]]) -> Beat? {
        for prescription in day.prescriptions.prefix(shown) {
            let id = prescription.exerciseID
            guard let tracking = Catalog.exercise(id)?.tracking, tracking == .weightReps || tracking == .reps,
                let text = VersusLastTime.toBeat(lastSets[id] ?? [])
            else { continue }
            return Beat(exerciseID: id, text: text)
        }
        return nil
    }

    /// "3 × 6–8 @ 8".
    private func sets(_ prescription: Prescription) -> String {
        [PlanText.setsAndReps(prescription), PlanText.rpe(prescription.rpe)].compactMap { $0 }.joined(separator: " ")
    }
}
