import SwiftUI

/// How long a change to a lift lasts.
public enum HowLong: Hashable, Sendable {
    /// Today's workout, or this week's.
    case once
    case fromNowOn
}

/// Where a change is made, which says what "just once" is there.
public enum HowLongPlace: Hashable, Sendable {
    /// Over a workout under way.
    case workout
    /// On a day of the program, this week.
    case programDay

    var once: LocalizedStringKey {
        switch self {
        case .workout: "Just today"
        case .programDay: "Just this week"
        }
    }
}

extension View {
    /// The one question after a change to a lift of the program, asked the
    /// same way wherever the change is made: just this once, or from now on.
    public func asksHowLong(
        isPresented: Binding<Bool>, in place: HowLongPlace, onPick: @escaping (HowLong) -> Void
    ) -> some View {
        confirmationDialog("How long should this last?", isPresented: isPresented, titleVisibility: .visible) {
            Button(place.once) { onPick(.once) }
            Button("From now on") { onPick(.fromNowOn) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("From now on also changes your program. You can undo it.")
        }
    }
}
