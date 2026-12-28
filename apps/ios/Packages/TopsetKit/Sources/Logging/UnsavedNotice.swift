import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Over the workout and its summary while what was logged isn't on the phone yet, with Try again. Takes no space
/// otherwise.
struct UnsavedNotice: View {
    @Environment(\.modelContext) private var context
    private let saves: SaveWatch

    init(saves: SaveWatch = .shared) { self.saves = saves }

    var body: some View {
        if saves.isUnsaved {
            Notice(
                .problem, title: Text("Your last sets aren’t saved"),
                detail: Text("Your iPhone may be full. Free up space, then try again before you close Topset.")
            ) {
                Button("Try again") { saves.tryAgain(context) }.buttonStyle(.pill)
            }
            .motionTransition(.fade)
        }
    }
}
