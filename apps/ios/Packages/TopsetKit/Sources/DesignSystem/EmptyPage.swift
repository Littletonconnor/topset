import SwiftUI

/// A whole page with nothing on it, such as a draft that was withdrawn while
/// its notification waited: the lifter in the landscape and what to do next.
/// A section with nothing in it uses `EmptyCard` instead.
public struct EmptyPage: View {
    private let exerciseID: String
    private let title: Text
    private let detail: Text

    /// - Parameter detail: where to go from here, never only what is gone.
    public init(_ exerciseID: String, title: Text, detail: Text) {
        self.exerciseID = exerciseID
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        ScrollView {
            SceneCard(exerciseID, title: title, detail: detail).padding(Space.s4)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Palette.bg)
    }
}

#Preview {
    EmptyPage(
        "front-rack-carry", title: Text("This draft is gone"),
        detail: Text("Your drafts are in Programs, under the change log."))
}
