import SwiftUI

/// What a kettlebell stands for, on the ground under a `KettlebellRack`.
public struct RackCaption: View {
    private let words: LocalizedStringKey

    public init(_ words: LocalizedStringKey) { self.words = words }

    public var body: some View {
        Text(words)
            .font(.topsetFootnote)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Space.s4)
    }
}
