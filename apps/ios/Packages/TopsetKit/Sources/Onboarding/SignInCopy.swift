import DesignSystem
import Store
import SwiftUI

/// One line for each way signing in can fail. Kept short and calm: the person
/// is standing in a gym, not debugging.
extension SignInError {
    var title: LocalizedStringKey {
        switch self {
        case .wrongCode: "That code didn't match."
        case .expiredCode: "That code has expired."
        case .tooSoon: "A code is on its way."
        case .offline: "No connection"
        case .failed: "Sign-in didn't finish."
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .wrongCode: "Check the newest email, or send a new code."
        case .expiredCode: "Codes last 10 minutes. Send a new one."
        case .tooSoon: "You can ask for another in a minute."
        case .offline: "Signing in needs the internet once. After that, Topset works offline."
        case .failed: "Try again, or use the other way in."
        }
    }

    var symbol: String {
        self == .offline ? "wifi.slash" : "exclamationmark.circle"
    }
}

/// A problem shown in place, under the thing it is about.
struct SignInProblem: View {
    let error: SignInError

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            Image(systemName: error.symbol)
                .font(.topsetHeadline)
                .foregroundStyle(error == .offline ? Palette.ink2 : Palette.alert)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(error.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(error.detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .accessibilityElement(children: .combine)
    }
}
