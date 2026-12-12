import DesignSystem
import SwiftUI
import WidgetKit

/// The volt "Start" or "Resume" capsule on Next workout. The whole widget is
/// the tap target and opens the app; the capsule says what the tap does.
struct WidgetCapsule: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label {
            Text(verbatim: title)
        } icon: {
            Image(systemName: systemImage)
        }
        .font(.topsetFootnote.weight(.bold))
        .labelStyle(.titleAndIcon)
        .foregroundStyle(Palette.onAccent)
        .padding(.horizontal, Space.s3)
        .frame(height: 32)
        .background(Palette.accent, in: .capsule)
        .widgetAccentable()
    }
}
