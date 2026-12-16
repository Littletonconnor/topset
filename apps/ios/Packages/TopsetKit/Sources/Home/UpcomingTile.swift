import Contracts
import DesignSystem
import Store
import SwiftUI

/// A widget Home will grow into, outlined in its own small shape: faint
/// picture, what it will show, and what unlocks it. Shown only on an early,
/// untouched Home, so the grid never ends in a blank stretch.
struct UpcomingTile: View {
    let type: WidgetType
    let facts: HomeStarter.Facts

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: 5) {
                Image(systemName: systemImage).font(.caption.weight(.bold))
                Text(label).font(.topsetLabel).lineLimit(1)
            }
            .foregroundStyle(Palette.ink2)
            picture
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .opacity(0.6)
            Text(shows).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink2).lineLimit(1)
            Text(unlock).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
                .minimumScaleFactor(0.9)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, minHeight: WidgetSizeClass.small.height, maxHeight: WidgetSizeClass.small.height)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous).strokeBorder(Palette.track, lineWidth: 1.5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), coming soon")
        .accessibilityValue(unlock)
    }

    private var label: String {
        switch type {
        case .week, .calendar: String(localized: "This week")
        default: type.title
        }
    }

    private var systemImage: String {
        switch type {
        case .week, .calendar: "calendar"
        case .strength: "chart.line.uptrend.xyaxis"
        case .records: "flag.fill"
        case .program: "list.bullet.rectangle"
        default: "chart.bar.fill"
        }
    }

    private var shows: String {
        switch type {
        case .week, .calendar: String(localized: "Your week")
        case .strength: String(localized: "Est. 1RM")
        case .records: String(localized: "Your bests")
        case .program: String(localized: "Your block")
        default: String(localized: "Sets per muscle")
        }
    }

    private var unlock: String {
        switch type {
        case .week, .calendar, .strength: String(localized: "After your first workout")
        case .records:
            facts.workouts == 0
                ? String(localized: "After two workouts") : String(localized: "After your next workout")
        case .program: String(localized: "Once you build one")
        default: String(localized: "After a week of training")
        }
    }

    @ViewBuilder
    private var picture: some View {
        switch type {
        case .week, .calendar:
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { _ in
                    Circle().strokeBorder(Palette.track, lineWidth: 1.75).frame(width: 16, height: 16)
                        .frame(maxWidth: .infinity)
                }
            }
        case .strength:
            Path { path in
                path.move(to: CGPoint(x: 0, y: 34))
                path.addCurve(
                    to: CGPoint(x: 140, y: 4), control1: CGPoint(x: 50, y: 30), control2: CGPoint(x: 90, y: 12))
            }
            .stroke(Palette.ink3, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [5, 6]))
            .frame(height: 38)
        case .records:
            Image(systemName: "flag").font(.title.weight(.light)).foregroundStyle(Palette.ink3)
        default:
            HStack(spacing: 3) {
                ForEach(0..<8, id: \.self) { _ in Capsule().fill(Palette.track).frame(height: 7) }
            }
        }
    }
}
