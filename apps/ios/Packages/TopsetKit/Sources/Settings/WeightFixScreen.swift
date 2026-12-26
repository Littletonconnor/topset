import Contracts
import DesignSystem
import Store
import SwiftUI

/// The pace has been off for weeks: the scale that shows it, and the one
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
                scale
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

    /// This week's average beside how far the hand has moved.
    private var scale: some View {
        PictureCard(height: WeightDial.size.height, aside: WeightDial.aside) {
            PictureWords(
                String(localized: "Now"),
                [.init(BodyText.number(.bodyweightLb, average), BodyText.symbol(.bodyweightLb))],
                detail: String(localized: "\(BodyText.number(.bodyweightLb, read.goal.startLb)) at the start"))
        } picture: {
            WeightGoalDial(read: read)
        }
    }

    private var average: Double { read.weeks.last?.averageLb ?? read.goal.startLb }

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
