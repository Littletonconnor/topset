import DesignSystem
import Foundation
import SwiftUI

/// Counts down to the next allowed code, then becomes the "Send a new code"
/// button.
struct ResendCountdown: View {
    let sentAt: Date
    let onResend: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let left = ResendClock.secondsLeft(sentAt: sentAt, now: context.date)
            if left > 0 {
                Text("New code in \(ResendClock.label(left))")
                    .font(.topsetCallout)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .frame(minHeight: HitTarget.min)
            } else {
                Button("Send a new code", action: onResend)
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.accentText)
                    .frame(minHeight: HitTarget.min)
            }
        }
    }
}
