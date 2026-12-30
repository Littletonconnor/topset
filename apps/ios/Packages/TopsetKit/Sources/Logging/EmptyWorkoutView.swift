import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A workout with no lifts yet: an empty bar on its rack, then the lifter's own lifts, each with the set it opens on.
/// A tap starts one; the dock's search finds any other. With few lifts of their own, good ones to start with follow.
struct EmptyWorkoutView<Waiting: View>: View {
    let athlete: Athlete?
    /// The page has gone up under the bar, which takes the app's own colours again.
    @Binding var isScrolled: Bool
    let onPick: (String) -> Void
    /// Your AI's change to today, over the lifts.
    @ViewBuilder let waiting: Waiting

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    /// Read once as the workout opens.
    @State private var choices = LiftChoices()

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        GeometryReader { proxy in
            let bars = proxy.safeAreaInsets
            SkyScroll(
                place: SkyPlace(top: bars.top, margin: bars.leading, width: proxy.size.width), light: light,
                spacing: Space.s5
            ) {
                isScrolled = $0
            } sky: { place in
                SkyHeader(.emptyBar, place: place, light: light) {
                    SkyWords(title: String(localized: "What’s first?"))
                } ground: {
                }
            } rest: {
                UnsavedNotice()
                waiting
                if !choices.own.isEmpty {
                    TitledSection("Your lifts") { list(choices.own) }
                }
                if !choices.starters.isEmpty {
                    TitledSection(choices.own.isEmpty ? "Good first lifts" : "More to try") { list(choices.starters) }
                }
            }
            .scrollEdgeEffectHidden(true, for: .top)
            .ignoresSafeArea(edges: .top)
        }
        .onAppear { choices = WorkoutLog(context: context).liftChoices(for: athlete) }
        .onDisappear { isScrolled = false }
    }

    private func list(_ lifts: [LiftChoices.Lift]) -> some View {
        VStack(spacing: 0) {
            ForEach(lifts) { lift in
                if lift != lifts.first { Divider().overlay(Palette.separator) }
                Button {
                    onPick(lift.id)
                } label: {
                    row(lift)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }

    private func row(_ lift: LiftChoices.Lift) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.id, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if let figure = lift.figure {
                    Text(verbatim: figure).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "plus").font(.topsetHeadline).foregroundStyle(Palette.accentText)
                .inFixedShape()
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 64)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Starts this lift")
    }
}
