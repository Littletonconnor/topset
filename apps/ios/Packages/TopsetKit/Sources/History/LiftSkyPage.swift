import DesignSystem
import SwiftUI

/// A lift's page, the lifter's own or a friend's: the sky with its pins from the very top of the screen, then the
/// switch for how far back they go and the rest, on a page that slides up over the ground.
struct LiftSkyPage<Rest: View>: View {
    let exerciseID: String
    /// "Barbell Bench Press", or "Justin’s Back Squat".
    let title: String
    /// Nil while the workouts are being read.
    let picture: SkyPicture?
    let isEmpty: Bool
    /// "Your first time", on the lifter's own.
    var emptyNote: String?
    @Binding var period: ExerciseScreen.Period
    /// The ranges to offer; the switch goes when there is nothing to look back on.
    let periods: [ExerciseScreen.Period]
    @Binding var selected: LiftPins.Pin.ID?
    @ViewBuilder let rest: Rest

    var body: some View {
        let light = TrailLight(at: .now)
        SkyPage(title: title, light: light) { place in
            LiftSkyScene(
                exerciseID: exerciseID, title: title, picture: picture, isEmpty: isEmpty, emptyNote: emptyNote,
                place: place, light: light, selected: $selected)
        } rest: {
            if !periods.isEmpty { PeriodSwitch(periods: periods, period: $period) }
            rest
        }
    }
}
