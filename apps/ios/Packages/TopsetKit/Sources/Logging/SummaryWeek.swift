import DesignSystem
import SwiftUI

/// The week this workout fed, on Workout complete, drawn the way Home draws
/// it: "This week" with the count beside it, then the seven discs on the page
/// itself, with no card and no line under them. Today's disc fills as the
/// workout-done chime plays. VoiceOver hears the count and what closes the week.
struct SummaryWeek: View {
    let week: WorkoutSummaryText.Week

    @State private var landed = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("This week")
                Spacer(minLength: Space.s2)
                Text(verbatim: week.short)
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            .padding(.horizontal, Space.s1)
            WeekDiscs(days: week.days, landed: landed)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
        .onAppear { landed = true }
    }

    private var spoken: String {
        ["This week", week.short, week.line].compactMap(\.self).joined(separator: ". ")
    }
}
