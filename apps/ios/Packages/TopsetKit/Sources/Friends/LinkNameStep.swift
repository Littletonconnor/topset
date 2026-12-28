import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter's first name, before the link that carries it.
struct LinkNameStep: View {
    let athlete: Athlete

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            FirstNameAsk(detail: FirstNameAsk.onLink, button: String(localized: "Continue")) { name in
                Profile(context: context).setName(name, for: athlete)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }
}
