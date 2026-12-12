import DesignSystem
import SwiftUI

/// One dot per exercise and one for the list: the page you're on is a volt
/// pill, finished exercises are solid, the rest are faint. Tapping a dot
/// opens that page.
struct PagerDots: View {
    struct Dot: Identifiable {
        let id: String
        let isDone: Bool
    }

    let dots: [Dot]
    @Binding var page: String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(dots) { dot in
                Button {
                    page = dot.id
                } label: {
                    Capsule()
                        .fill(color(dot))
                        .frame(width: dot.id == page ? 20 : 7, height: 7)
                        .frame(height: 24)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.snappy, value: page)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \((dots.firstIndex { $0.id == page } ?? 0) + 1) of \(dots.count)")
    }

    private func color(_ dot: Dot) -> Color {
        if dot.id == page { return Palette.accent }
        return dot.isDone ? Palette.ink2 : Palette.ink3.opacity(0.5)
    }
}
