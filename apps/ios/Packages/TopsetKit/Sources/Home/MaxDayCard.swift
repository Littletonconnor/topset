import DesignSystem
import Store
import SwiftUI
import Training

/// Today's card on a max day, and on the two rest days before it: the attempts
/// at each lift with the button that starts them, or rest and when the day is.
struct MaxDayCard: View {
    let run: MaxDayRun
    let today: MaxDayRun.Today
    let now: Date
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        let lifts = run.testing()
        VStack(alignment: .leading, spacing: 0) {
            LiftSceneHeader(
                lifts.first?.exerciseID ?? "back-squat", eyebrow: eyebrow, title: title, light: TrailLight(at: now))
            VStack(alignment: .leading, spacing: Space.s4) {
                if today == .rest {
                    Text("Sleep and eat well. Your light sets are done.").font(.topsetBody)
                        .foregroundStyle(Palette.ink2)
                }
                VStack(alignment: .leading, spacing: Space.s3) { ForEach(lifts) { row($0) } }
                if today == .day {
                    CardButton("Start max day", .filled, systemImage: "play.fill") { onRoute(.startMaxDay) }
                } else {
                    CardButton("See the weeks", .tinted) { onRoute(.maxDay) }
                }
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var eyebrow: String {
        today == .day ? String(localized: "Three attempts at each lift") : MaxDayText.whenIs(run, at: now)
    }

    private var title: String { today == .day ? String(localized: "Max day") : String(localized: "Rest today") }

    private func row(_ lift: MaxDayRun.Lift) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 40)
            SideBySide {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
            } trailing: {
                Text(verbatim: MaxDayText.attempts(lift)).font(.topsetCallout).monospacedDigit()
                    .foregroundStyle(Palette.ink)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
