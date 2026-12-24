import DesignSystem
import Store
import SwiftUI

/// The pace has been off for weeks: the trail that shows it, and the one
/// change to eating that brings it back.
struct WeightFixScreen: View {
    let read: WeightTrailRead
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: WeightGoalText.off(read)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: WeightGoalText.lead(read)).font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s2)
                WeightTrail(read).clipShape(.rect(cornerRadius: Radius.xl))
                TitledSection("The fix") { fix }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(String(localized: "Your weight"))
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton("Got it") { answer(isHappy: false) }
                SecondaryButton("I’m happy with this pace") { answer(isHappy: true) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }

    private var fix: some View {
        let words = WeightGoalText.fix(read)
        return HStack(spacing: Space.s3) {
            RowIcon("fork.knife")
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: words.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: words.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private func answer(isHappy: Bool) {
        WeightGoal.answer(isHappy: isHappy)
        onClose()
    }
}

extension WeightTrail {
    /// A weight goal's trail, from its first day to its flag.
    init(_ read: WeightTrailRead) {
        let weeks = Double(WeightGoal.weeks)
        let day = { (date: Date) in date.formatted(.dateTime.month(.abbreviated).day()) }
        self.init(
            marks: read.weeks.map { Mark(along: $0.at / weeks, value: $0.averageLb) },
            course: Course(start: read.line(0), end: read.flagLb, reach: read.reachLb),
            dates: (day(read.goal.startedAt), day(read.goal.endsOn)))
    }
}
