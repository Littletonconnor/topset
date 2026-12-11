import DesignSystem
import Foundation
import SwiftUI

/// Opens the Mail app, where the code is waiting.
struct OpenMailButton: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let mail = URL(string: "message:") { openURL(mail) }
        } label: {
            Label("Open Mail", systemImage: "envelope")
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, Space.s4)
                .frame(minHeight: HitTarget.min)
                .background(Palette.fillControl, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}
