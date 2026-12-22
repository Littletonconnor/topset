import Contracts
import DesignSystem
import SwiftUI

/// A kind's board in miniature, for the gallery: the same marks the running
/// board uses (you in blue, others in grey), drawn from fixed sample figures.
/// Decorative; the card's words say what it shows.
struct ChallengePicture: View {
    let kind: ChallengeKind

    var body: some View {
        Group {
            switch kind {
            case .week:
                VStack(spacing: Space.s2) {
                    DiscRow(name: "You", days: [1, 1, 0, 1, 0, 0, 0], me: true, value: "3 of 4")
                    DiscRow(name: "Riley", days: [1, 0, 1, 0, 0, 0, 0], me: false, value: "2 of 5")
                }
            case .both:
                VStack(spacing: Space.s2) {
                    DiscRow(name: "You", days: [1, 1, 0, 1, 1, 0, 0], me: true, value: nil, done: true)
                    DiscRow(name: "Riley", days: [1, 0, 1, 1, 0, 1, 0], me: true, value: nil, done: true)
                }
            case .duel:
                DuelPicture()
            case .league:
                PodiumPicture()
            case .goal:
                TotalPicture(total: "38", of: "of 60 days", mine: 0.22, others: 0.41)
            case .miles:
                VStack(spacing: Space.s2) {
                    BarRow(name: "You", share: 0.82, me: true)
                    BarRow(name: "Alex", share: 0.6, me: false)
                }
            case .milesRace:
                VStack(spacing: Space.s2) {
                    BarRow(name: "Maya", share: 0.9, me: false)
                    BarRow(name: "You", share: 0.74, me: true)
                    BarRow(name: "Jo", share: 0.55, me: false)
                }
            case .milesGoal:
                TotalPicture(total: "86", of: "of 120", mine: 0.3, others: 0.42)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        // A drawing at a fixed height; the card's words grow, not the picture's.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityHidden(true)
    }
}

/// A name, seven day discs and a count, as on the Workouts duel board.
private struct DiscRow: View {
    let name: String
    let days: [Int]
    let me: Bool
    let value: String?
    var done = false

    var body: some View {
        HStack(spacing: Space.s2) {
            Text(verbatim: name)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .frame(width: 44, alignment: .leading)
            HStack(spacing: 5) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, trained in
                    Circle()
                        .strokeBorder(trained == 1 ? Color.clear : Palette.ink3, lineWidth: 1.5)
                        .background(Circle().fill(trained == 1 ? (me ? Palette.accent : Palette.ink3) : Color.clear))
                        .frame(width: 16, height: 16)
                }
            }
            Spacer(minLength: Space.s2)
            if let value {
                Text(verbatim: value).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
                    .monospacedDigit()
            }
            if done {
                Image(systemName: "checkmark").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
            }
        }
    }
}

/// Two est. max climbs against the dashed usual pace, as on the Lift duel board.
private struct DuelPicture: View {
    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            var pace = Path()
            pace.move(to: CGPoint(x: 4, y: height - 6))
            pace.addLine(to: CGPoint(x: width - 4, y: 8))
            context.stroke(pace, with: .color(Palette.ink3), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
            var you = Path()
            you.move(to: CGPoint(x: 4, y: height - 6))
            you.addCurve(
                to: CGPoint(x: width - 16, y: 10), control1: CGPoint(x: width * 0.35, y: height * 0.7),
                control2: CGPoint(x: width * 0.6, y: height * 0.2))
            context.stroke(you, with: .color(Palette.accent), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
            var them = Path()
            them.move(to: CGPoint(x: 4, y: height - 6))
            them.addCurve(
                to: CGPoint(x: width - 16, y: height * 0.45), control1: CGPoint(x: width * 0.4, y: height * 0.85),
                control2: CGPoint(x: width * 0.65, y: height * 0.55))
            context.stroke(them, with: .color(Palette.ink2), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
    }
}

/// Last week's top three, you first, as on the Workouts race board.
private struct PodiumPicture: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: Space.s3) {
            step(place: "2", height: 44, me: false)
            step(place: "1", height: 64, me: true)
            step(place: "3", height: 30, me: false)
        }
    }

    private func step(place: String, height: CGFloat, me: Bool) -> some View {
        VStack(spacing: Space.s1) {
            Image(systemName: "person.crop.circle.fill")
                .font(.topsetTitle3)
                .foregroundStyle(Palette.ink3)
            Text(verbatim: place)
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(me ? Palette.onAccent : Palette.ink)
                .padding(.top, Space.s1)
                .frame(width: 54, height: height, alignment: .top)
                .background(me ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
        }
    }
}

/// One shared total: the big figure, then one bar (you blue, everyone else grey).
private struct TotalPicture: View {
    let total: String
    let of: String
    let mine: Double
    let others: Double

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: total).font(.topsetTitle1).foregroundStyle(Palette.ink).monospacedDigit()
                Text(verbatim: of).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    Rectangle().fill(Palette.accent).frame(width: proxy.size.width * mine)
                    Rectangle().fill(Palette.ink3).frame(width: proxy.size.width * others)
                    Spacer(minLength: 0)
                }
                .background(Palette.fillControl)
                .clipShape(.capsule)
            }
            .frame(height: 10)
        }
    }
}

/// A name and one bar of distance, as on the miles boards.
private struct BarRow: View {
    let name: String
    let share: Double
    let me: Bool

    var body: some View {
        HStack(spacing: Space.s2) {
            Text(verbatim: name)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .frame(width: 44, alignment: .leading)
            GeometryReader { proxy in
                Capsule()
                    .fill(me ? Palette.accent : Palette.ink3)
                    .frame(width: proxy.size.width * share)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.fillControl, in: .capsule)
            }
            .frame(height: 8)
        }
    }
}
