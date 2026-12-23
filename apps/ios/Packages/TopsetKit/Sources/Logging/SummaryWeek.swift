import DesignSystem
import SwiftUI

/// The week this workout fed, on Workout complete, drawn the way Home draws
/// it: "This week" with the count beside it, then the seven discs on the page
/// itself, with no card, and the program's next workout under them. Today's disc fills as the
/// workout-done chime plays. VoiceOver hears the count and what closes the week.
struct SummaryWeek: View {
    let week: WorkoutSummaryText.Week
    /// Off when the week's bar above already counts the days.
    var showsCount = true

    @State private var landed = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("This week")
                Spacer(minLength: Space.s2)
                if showsCount {
                    Text(verbatim: week.short)
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
            .padding(.horizontal, Space.s1)
            WeekRow(days: week.days, landed: landed)
            if let next = week.next {
                Text(verbatim: next)
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, Space.s1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
        .onAppear { landed = true }
    }

    private var spoken: String {
        ["This week", week.short, week.line, week.next].compactMap(\.self).joined(separator: ". ")
    }
}
