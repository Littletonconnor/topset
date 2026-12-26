import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Body with a weight goal: the average and the scale in one card, then what
/// the goal means for the lifter's lifts.
struct WeightGoalSections: View {
    let read: WeightTrailRead
    let trend: BodyTrend
    let lastLogged: Date
    let held: [HeldLift]
    let onOpen: (WeightFlow.Page) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Section(label: "Weight") {
            hero.listRowInsets(EdgeInsets())
            caption
            if read.isOff, !read.goal.isDone() {
                Button {
                    onOpen(.fix)
                } label: {
                    SettingsLabel(
                        "Get back on pace", verbatimDetail: WeightGoalText.fix(read).title, symbol: "fork.knife")
                }
            }
            Button {
                onOpen(.pick)
            } label: {
                Text(read.goal.isDone() ? "Pick what’s next" : "Change your goal").foregroundStyle(.tint)
            }
            NavigationLink(value: SettingsPage.measurement(MetricKind.bodyweightLb.rawValue)) {
                Text("Every weigh-in")
            }
        }
        lifts
    }

    /// The scale runs off the card's corner beside the number. At the largest
    /// text sizes the number takes the row.
    private var hero: some View {
        BodyHero(kind: .bodyweightLb, trend: averageOnly, lastLogged: lastLogged)
            .padding(.leading, Space.s4)
            .padding(.trailing, typeSize.isAccessibilitySize ? Space.s4 : WeightDial.aside)
            .padding(.vertical, Space.s4)
            .frame(minHeight: WeightDial.size.height, alignment: .topLeading)
            .background(alignment: .bottomTrailing) {
                if !typeSize.isAccessibilitySize { WeightGoalDial(read: read) }
            }
            .clipped()
    }

    /// The caption already says which way the weight is going.
    private var averageOnly: BodyTrend {
        var trend = trend
        trend.change4w = nil
        return trend
    }

    private var caption: some View {
        let done = read.goal.isDone() ? WeightGoalText.done(read) : nil
        let words = WeightGoalText.progress(read)
        let lead = Text(verbatim: done.map { "\($0.title) in \(WeightGoal.weeks) weeks." } ?? words.lead)
            .fontWeight(.semibold).foregroundStyle(Palette.ink)
        return Text("\(lead) \(done == nil ? words.detail : "")")
            .font(.topsetCallout)
            .foregroundStyle(Palette.ink2)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var lifts: some View {
        if read.goal.direction == .lose {
            if !held.isEmpty {
                Section(label: "Holding your strength") {
                    ForEach(held) { heldRow($0) }
                } footer: {
                    Text(
                        "While you lose weight, the same weights for the same reps mean you’re keeping your muscle. Your sets stay as they are."
                    )
                }
            }
        } else {
            Section(label: "What it means for your lifts") {
                SettingsLabel(
                    "Your sets stay as they are", detail: "Food does its work on the sets you already do",
                    symbol: "dumbbell")
                if read.goal.direction == .gain {
                    SettingsLabel(
                        "Your lifts should climb", detail: "A lift stuck for 3 weeks gets looked at",
                        symbol: "chart.line.uptrend.xyaxis")
                } else {
                    SettingsLabel(
                        "Your lifts still climb", detail: "More slowly than when you gain",
                        symbol: "chart.line.uptrend.xyaxis")
                }
            }
        }
    }

    private func heldRow(_ held: HeldLift) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(held.lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(held.lift.exerciseID)).foregroundStyle(Palette.ink)
                Text(verbatim: held.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if held.isHeld {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.onAccent, Palette.accent)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
