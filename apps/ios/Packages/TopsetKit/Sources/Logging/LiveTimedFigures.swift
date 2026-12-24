import DesignSystem
import SwiftUI
import Training

/// A class, a machine or a swim under way: the time largest, the heart rate
/// once something sends one, and the picture filling the rest of the page
/// behind the buttons. Where the text is too large for all of it, the page scrolls.
struct LiveTimedFigures<Header: View>: View {
    let reading: LiveRunReading
    let activity: CardioActivity
    let header: Header

    var body: some View {
        GeometryReader { proxy in
            // What Pause covers, so the lifter stands above it.
            let dock = proxy.safeAreaInsets.bottom
            ViewThatFits(in: .vertical) {
                VStack(spacing: Space.s4) {
                    figures
                    scene(clear: dock).frame(minHeight: 180).ignoresSafeArea(edges: .bottom)
                }
                ScrollView {
                    VStack(spacing: Space.s4) {
                        figures
                        scene(clear: 0).frame(height: 220)
                    }
                }
            }
        }
    }

    private var figures: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(.bottom, Space.s2)
            RunFigureLine(
                timeText(reading.seconds), label: nil, spoken: Text("Time"), lead: true, paused: reading.paused,
                rule: reading.heart != nil)
            LiveHeartLine(reading: reading)
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s4)
    }

    private func scene(clear: CGFloat) -> some View {
        LiftScene(activity.exerciseID, light: TrailLight(at: .now), clear: clear)
    }
}
