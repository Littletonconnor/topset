import DesignSystem
import Store
import SwiftUI

/// The pins over the whole screen, with who is ahead in the sky and the next workout at the foot.
struct TogetherScene: View {
    let week: TogetherWeek
    let action: TogetherAction?
    /// Opens a workout by its day key.
    let onOpen: (String) -> Void

    @State private var covered: CGFloat = 96
    /// Where the sky starts and the words end, on the screen.
    @State private var top: CGFloat = 0
    @State private var bottom: CGFloat = 0

    var body: some View {
        let light = TrailLight(at: .now)
        ZStack(alignment: .top) {
            WeekPins(week.pins, light: light, place: .screen(covered: covered, words: max(0, bottom - top))) {
                onOpen($0.id)
            }
            .onGeometryChange(for: CGFloat.self) {
                $0.frame(in: .global).minY
            } action: {
                top = $0
            }
            .clearStatusBar(on: light)
            .ignoresSafeArea()
            words
                .foregroundStyle(light.ink)
                .padding(.bottom, Space.s2)
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).maxY
                } action: {
                    bottom = $0
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .picturePanel(covered: $covered) { foot }
    }

    private var words: some View {
        VStack(spacing: Space.s1) {
            Text(verbatim: TogetherText.program(week)).font(.topsetFootnote)
            Text(verbatim: TogetherText.title(week)).font(.topsetLargeTitle).accessibilityAddTraits(.isHeader)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.s4)
    }

    @ViewBuilder private var foot: some View {
        switch action {
        case .start(let name, let start):
            PrimaryButton("Start \(name)", systemImage: "play.fill", action: start)
        case .wait(let words):
            Text(verbatim: words).font(.topsetHeadline).foregroundStyle(.white).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
        case nil:
            Color.clear.frame(height: 1)
        }
    }
}
