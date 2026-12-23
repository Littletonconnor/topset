import DesignSystem
import SwiftUI

/// A row's button, drawn as `PillButtonStyle` draws it.
struct GuidePill: View {
    let title: GuideTopic.Words

    var body: some View {
        Button {
        } label: {
            Text(verbatim: String(localized: title))
        }
        .buttonStyle(PillButtonStyle())
    }
}
