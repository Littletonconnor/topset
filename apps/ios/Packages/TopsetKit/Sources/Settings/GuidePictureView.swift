import DesignSystem
import SwiftUI
import Training

/// Draws a topic's picture. Nothing in it taps; the page around it says so to
/// VoiceOver and touches.
struct GuidePictureView: View {
    let picture: GuidePicture

    var body: some View {
        switch picture {
        case .rows(let rows): GuideRowsCard(rows: rows)
        case .setCard: GuideSetCard()
        case .rating(let repsLeft): GuideRatingKeys(repsLeft: repsLeft)
        case .restBar: GuideRestBar()
        case .liftStrip(let lifts): strip(lifts)
        case .lockScreen: GuideLockScreen()
        case .spoken(let phrases): spoken(phrases)
        case .week: week
        case .run: run
        }
    }

    private func strip(_ lifts: [String]) -> some View {
        HStack(spacing: Space.s2) {
            ForEach(Array(lifts.enumerated()), id: \.element) { index, lift in
                ExerciseIcon(lift, size: 48)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Space.s2)
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.md))
                    .overlay {
                        if index == 0 {
                            RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.accentText, lineWidth: 2)
                        }
                    }
            }
        }
    }

    private func spoken(_ phrases: [GuideTopic.Words]) -> some View {
        VStack(alignment: .trailing, spacing: Space.s2) {
            ForEach(Array(phrases.enumerated()), id: \.offset) { _, phrase in
                Text(verbatim: "“\(String(localized: phrase))”")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s3)
                    .cardSurface()
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    /// Monday to Sunday with three days trained and today still to do.
    private var week: some View {
        let monday = Date(timeIntervalSinceReferenceDate: 0)
        let letters = [
            String(localized: "M"), String(localized: "T"), String(localized: "W"), String(localized: "T"),
            String(localized: "F"), String(localized: "S"), String(localized: "S"),
        ]
        let days = letters.enumerated().map { index, letter in
            WeekRowDay(
                date: monday.addingTimeInterval(Double(index) * 86_400), letter: letter, isToday: index == 4,
                past: index < 4, lifted: [0, 1, 3].contains(index), planned: index == 4)
        }
        return Card {
            VStack(spacing: Space.s4) {
                WeekRow(days: days)
                HStack {
                    Text("Bench, 14 sets").font(.topsetBody).foregroundStyle(Palette.ink)
                    Spacer(minLength: Space.s2)
                    GuidePill(title: "Do this again")
                }
            }
        }
    }

    private var run: some View {
        let miles = DistanceUnit.long.symbol() == .miles
        return RunFiguresCard(
            time: "24:10", distance: miles ? "2.42" : "3.90", unit: miles ? "mi" : "km",
            figures: [
                RunCardFigure(
                    label: String(localized: "Pace"), value: miles ? "9:59" : "6:12", unit: miles ? "/mi" : "/km",
                    isHeart: false)
            ])
    }
}
