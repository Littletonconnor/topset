import DesignSystem
import SwiftUI

/// How a race ended, in words at the top of its page. It tells the page how
/// far down it reaches, so the plate on the horizon stays below it.
struct RaceTitle: View {
    private let title: String
    private let detail: String
    @Binding private var bottom: CGFloat

    init(_ title: String, detail: String, bottom: Binding<CGFloat>) {
        self.title = title
        self.detail = detail
        _bottom = bottom
    }

    var body: some View {
        VStack(spacing: Space.s1) {
            Text(verbatim: title).font(.topsetLargeTitle)
            Text(verbatim: detail).font(.topsetBody)
        }
        .foregroundStyle(Palette.ink)
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .combine)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height + $0.safeAreaInsets.top
        } action: {
            bottom = $0 + Space.s3
        }
    }
}
