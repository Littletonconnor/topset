import DesignSystem
import SwiftUI

/// A file that brings nothing in, and why: one Topset can't read, or one
/// whose workouts are all here already.
struct ImportProblemView: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let systemImage: String
    let onDone: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(detail)
        }
        .safeAreaBar(edge: .bottom) {
            Button("Done", action: onDone)
                .font(.topsetHeadline)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .padding(.horizontal, Space.s4)
        }
    }
}
