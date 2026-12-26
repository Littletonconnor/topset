import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// One workout of the program lift by lift: the lifter's top sets beside each friend's, a gold star on a new
/// best. A friend who keeps their weights private shows a check for each lift done.
struct TogetherDayScreen: View {
    let dayKey: String
    let week: TogetherWeek

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var day: TogetherDay?

    var body: some View {
        ScrollView {
            if let day {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: day.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                        if isInColumns(day) { heads(day) }
                        ForEach(day.lifts) { lift in
                            if isInColumns(day) || lift.id != day.lifts.first?.id {
                                Divider().padding(.horizontal, Space.s4)
                            }
                            row(lift, in: day)
                        }
                    }
                    .cardSurface()
                    ForEach(day.sides.filter(\.keepsLifts)) { side in
                        Text("\(side.person.name ?? "") keeps their lifts private.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    if day.lifts.contains(where: { $0.figures.values.contains(where: \.isBest) }) { NewBestMark() }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .background(Palette.bg)
        .titleOnScroll(day?.name ?? "")
        .onAppear { day = TogetherDay.read(dayKey, in: week, context: context) }
    }

    /// Two people stand side by side; more, or the largest text, go one under the other.
    private func isInColumns(_ day: TogetherDay) -> Bool { day.sides.count == 2 && !typeSize.isAccessibilitySize }

    private func heads(_ day: TogetherDay) -> some View {
        HStack(spacing: Space.s3) {
            ForEach(day.sides) { side in
                HStack(spacing: Space.s2) {
                    face(side.person, size: 36)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: side.person.name ?? String(localized: "You")).font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: side.doneOn.map { TogetherDayScreen.when($0) } ?? String(localized: "To do"))
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.leading, Space.s4 + 44 + Space.s3)
        .padding(.trailing, Space.s4)
        .padding(.vertical, Space.s3)
    }

    private func row(_ lift: TogetherDay.Lift, in day: TogetherDay) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if isInColumns(day) {
                    HStack(spacing: Space.s3) {
                        ForEach(day.sides) { side in
                            figure(lift.figures[side.id]).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                } else {
                    ForEach(day.sides.filter { lift.figures[$0.id] != nil }) { side in
                        HStack(spacing: Space.s2) {
                            face(side.person, size: 24)
                            figure(lift.figures[side.id])
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Catalog.name(lift.exerciseID)))
        .accessibilityValue(Text(verbatim: Self.spoken(lift, sides: day.sides)))
    }

    @ViewBuilder private func figure(_ figure: TogetherDay.Figure?) -> some View {
        if let figure {
            HStack(spacing: Space.s1) {
                if let set = figure.set {
                    Text(verbatim: set).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                } else {
                    Image(systemName: "checkmark").font(.topsetFootnote).foregroundStyle(Palette.accentText)
                }
                if figure.isBest { NewBestMark(.star) }
            }
        } else {
            // Holds the column open, so the other person's set stays under their name.
            Color.clear.frame(height: 1)
        }
    }

    private func face(_ person: TogetherWeek.Person, size: CGFloat) -> some View {
        FriendFace(
            id: person.id, name: person.name ?? "", me: person.isMe, size: size,
            color: PlateColor(place: person.place))
    }

    /// "Today", "Monday".
    static func when(_ localDate: String, now: Date = .now) -> String {
        FriendsText.when(localDate, starting: true, now: now)
    }

    /// "You: 185 × 5 @ 8, new best. Maya: done".
    static func spoken(_ lift: TogetherDay.Lift, sides: [TogetherDay.Side]) -> String {
        sides.compactMap { side in
            lift.figures[side.id].map { figure in
                let best = figure.isBest ? String(localized: ", new best") : ""
                return
                    "\(side.person.name ?? String(localized: "You")): \(figure.set ?? String(localized: "done"))\(best)"
            }
        }.joined(separator: ". ")
    }
}
