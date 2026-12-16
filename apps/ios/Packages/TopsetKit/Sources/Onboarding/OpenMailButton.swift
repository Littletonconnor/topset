import DesignSystem
import Foundation
import SwiftUI

/// Opens the Mail app, where the code is waiting.
struct OpenMailButton: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button("Open Mail", systemImage: "envelope") {
            if let mail = URL(string: "message:") { openURL(mail) }
        }
        .buttonStyle(.pill)
    }
}
