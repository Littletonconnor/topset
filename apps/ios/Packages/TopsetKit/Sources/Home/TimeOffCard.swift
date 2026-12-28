import DesignSystem
import Store
import SwiftUI

/// Today's card after a week or so off, in place of the workout: the program's
/// weeks as stacks, and whether to pick it up where it was left or go on. One
/// tap answers it and the workout takes its place.
struct TimeOffCard: View {
    let timeOff: TimeOff
    /// The workouts a week asks for, and the program's lighter weeks.
    let planned: Int
    let easy: Set<Int>
    let onPickUp: () -> Void
    let onGoOn: () -> Void

    /// The week the picture marks, above its foot.
    private static let stacks: CGFloat = 152

    @Environment(\.skyTime) private var skyTime

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        VStack(alignment: .leading, spacing: 0) {
            SceneHeader(
                eyebrow: TodayCard.welcome, title: TimeOffText.title(timeOff), light: light, below: Self.stacks
            ) {
                BlockStacks(done: timeOff.done, planned: planned, easy: easy, current: timeOff.week, light: light)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: TimeOffText.detail(timeOff)).font(.topsetBody).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, Space.s4)
                CardButton(verbatim: TimeOffText.pickUp(timeOff), .filled, action: onPickUp)
                Button(action: onGoOn) {
                    Text(verbatim: TimeOffText.goOn(timeOff))
                        .font(.topsetCallout.weight(.semibold))
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .padding(.top, Space.s1)
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
