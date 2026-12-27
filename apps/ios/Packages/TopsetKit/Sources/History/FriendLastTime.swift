import DesignSystem
import SwiftUI

/// The day a friend last did the lift, while their weights are yet to show. With
/// weights the card is `NextTimeCard`, as the lifter's own is.
struct FriendLastTime: View {
    let date: Date

    var body: some View {
        Card {
            SideBySide(alignment: .firstTextBaseline) {
                Text("Last time").font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
            } trailing: {
                Text(date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    .font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
