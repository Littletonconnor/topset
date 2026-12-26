import SwiftUI

/// What a scene needs for its lifter to do the lift.
struct LiftPlay {
    let motion: LiftMotion
    /// The guide's cues, by their phases.
    let cues: [String]
    /// Counts up each time the lift is asked for again.
    let replays: Int
    /// Called with the cue the lifter is on, and with nil between cues and at the end.
    let onCue: (String?) -> Void
}

/// The lifter doing two reps, then resting in their drawing. A new count of
/// `replays` starts them over.
struct MovingLifter: View {
    let drawing: String
    let light: TrailLight
    let layout: LiftSceneLayout
    let play: LiftPlay

    /// When the reps began. Nil while the lifter rests.
    @State private var began: Date?

    static let reps = 2

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: began == nil)) { timeline in
            let moment = began.flatMap {
                play.motion.moment(at: timeline.date.timeIntervalSince($0), reps: Self.reps)
            }
            LitLifter(drawing: drawing, light: light, layout: layout, lift: moment.map { (play.motion, $0.pose) })
                .onChange(of: moment.flatMap { play.motion.cue(at: $0, in: play.cues) }) { _, cue in play.onCue(cue) }
        }
        .task(id: play.replays) {
            began = .now
            try? await Task.sleep(for: .seconds(play.motion.seconds * Double(Self.reps)))
            // Asked for again part way through: the new reps end it.
            guard !Task.isCancelled else { return }
            began = nil
        }
    }
}
