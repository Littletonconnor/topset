import Contracts
import DesignSystem
import SwiftUI

/// A lift's page, the lifter's own or a friend's: the sky with its dots from
/// the very top of the screen, then the rest on a page that slides up over the
/// ground. The range is a menu in the bar.
struct LiftSkyPage<Rest: View>: View {
    let exerciseID: String
    /// "Barbell Bench Press", or "Justin’s Back Squat".
    let title: String
    /// Nil while the workouts are being read.
    let lift: LiftDots?
    let isEmpty: Bool
    /// "Your first time", on the lifter's own.
    var emptyNote: String?
    @Binding var period: ExerciseScreen.Period
    /// The ranges to offer; the menu goes when there is nothing to choose.
    let periods: [ExerciseScreen.Period]
    @Binding var selected: LiftDots.Dot?
    @ViewBuilder let rest: Rest

    /// The sky for `lift` at the page's width, kept so touching a dot never works it out again.
    @State private var picture: SkyPicture?

    /// What the picture is worked out from.
    private struct Asked: Equatable {
        let lift: LiftDots?
        let width: CGFloat
    }

    var body: some View {
        let light = TrailLight(at: .now)
        SkyPage(title: title, light: light) { place in
            LiftSkyScene(
                exerciseID: exerciseID, title: title, picture: picture, isEmpty: isEmpty, emptyNote: emptyNote,
                place: place, light: light, selected: $selected
            )
            .task(id: Asked(lift: lift, width: place.width)) { await draw(width: place.width) }
        } rest: {
            rest
        }
        .toolbar {
            if !periods.isEmpty {
                ToolbarItem(placement: .topBarTrailing) { range }
            }
        }
    }

    private func draw(width: CGFloat) async {
        guard let lift else {
            picture = nil
            return
        }
        let fresh = await SkyPicture.make(lift, width: width)
        // Cancelled when the range changes, so a slow one never lands late.
        guard !Task.isCancelled else { return }
        picture = fresh
    }

    private var range: some View {
        Menu {
            Picker("Range", selection: $period) {
                ForEach(periods) { Text(verbatim: $0.menuTitle).tag($0) }
            }
        } label: {
            HStack(spacing: Space.s1) {
                Text(verbatim: period.rawValue)
                Image(systemName: "chevron.down").imageScale(.small)
            }
            .font(.topsetBody.weight(.semibold))
        }
        .accessibilityLabel(Text("Range"))
        .accessibilityValue(Text(verbatim: period.words))
    }
}
