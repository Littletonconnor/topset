import DesignSystem
import Store
import SwiftUI

/// In place of a friend's chart when the phone has none of their workouts on
/// the lift: what is true right now, and Try again where that can help.
struct FriendLiftMissing: View {
    /// "Justin".
    let name: String
    /// "Back Squat".
    let lift: String
    let outcome: FriendLiftsRead
    let onRetry: () -> Void

    /// Most reads answer within a second, so nothing flashes by before the chart.
    @State private var waited = false

    var body: some View {
        let words = Self.words(outcome, name: name, lift: lift)
        // A stack, so the wait runs while there is nothing in it.
        VStack(alignment: .leading, spacing: 0) {
            if let problem = words.problem {
                Notice(
                    .attention, systemImage: outcome == .offline ? "wifi.slash" : nil, title: Text(verbatim: problem),
                    detail: Text(verbatim: words.detail)
                ) {
                    if Self.canRetry(outcome) {
                        Button("Try again", action: onRetry).buttonStyle(.pill)
                    }
                }
            } else if waited {
                Text(verbatim: words.detail).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: outcome) {
            waited = false
            try? await Task.sleep(for: .seconds(1))
            waited = !Task.isCancelled
        }
    }

    /// Asking again can't sign the lifter in.
    static func canRetry(_ outcome: FriendLiftsRead) -> Bool { outcome == .offline || outcome == .failed }

    /// Only a phone with no connection is called offline.
    static func words(_ outcome: FriendLiftsRead, name: String, lift: String) -> (problem: String?, detail: String) {
        switch outcome {
        case .reading:
            (nil, String(localized: "Getting \(name)’s workouts…"))
        case .done:
            (nil, String(localized: "\(name) has no recent \(lift) workouts to show."))
        case .offline:
            (
                String(localized: "You’re offline"),
                String(localized: "\(name)’s workouts show here when you’re back online.")
            )
        case .needsAccount:
            (String(localized: "Sign in again"), String(localized: "Then \(name)’s workouts show here."))
        case .failed:
            (
                String(localized: "\(name)’s workouts didn’t load"),
                String(localized: "Topset couldn’t get them just now.")
            )
        }
    }
}
