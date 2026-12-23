import SwiftUI

/// A dot for each page of a swipe, the one you are on darker. iOS's own are
/// white, so they vanish on a light page.
public struct PageDots: View {
    private let count: Int
    private let page: Int
    private let onPicture: Bool
    private let go: (Int) -> Void

    /// - Parameters:
    ///   - onPicture: white, for a dark picture under them.
    ///   - go: turns to a page, for VoiceOver's swipe up and down.
    public init(count: Int, page: Int, onPicture: Bool = false, go: @escaping (Int) -> Void) {
        self.count = count
        self.page = page
        self.onPicture = onPicture
        self.go = go
    }

    public var body: some View {
        HStack(spacing: Space.s2) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill((onPicture ? Color.white : Palette.ink).opacity(index == page ? 1 : 0.35))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page")
        .accessibilityValue("\(page + 1) of \(count)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: go(min(page + 1, count - 1))
            case .decrement: go(max(page - 1, 0))
            @unknown default: break
            }
        }
    }
}

#Preview {
    PageDots(count: 3, page: 1) { _ in }.padding()
}
