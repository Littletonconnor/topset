import DesignSystem
import Store
import SwiftUI

/// The running program's week with friends, on Friends beside the challenges: everyone's pin, and how it stands.
struct TogetherCard: View {
    let week: TogetherWeek

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: TogetherRoute()) {
            VStack(spacing: 0) {
                if !typeSize.isAccessibilitySize {
                    WeekPins(week.pins, light: TrailLight(at: .now), hasFaces: false).frame(height: 150)
                }
                HStack(spacing: Space.s3) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: TogetherText.title(week)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(verbatim: TogetherText.program(week)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    .maxLines(2)
                    Spacer(minLength: Space.s2)
                    Chevron()
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .frame(minHeight: 64)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }
}

/// The week side by side, pushed from its card.
struct TogetherRoute: Hashable {}

extension TogetherWeek {
    /// Everyone's week as a loading pin, the lifter's first.
    var pins: [WeekPin] {
        let hasWeeks = TogetherText.hasDifferentWeeks(self) || friends.contains { !$0.counts }
        return people.map { person in
            WeekPin(
                id: person.id, owner: person.isMe ? .me : .friend, name: person.name ?? String(localized: "You"),
                detail: hasWeeks ? TogetherText.week(of: person) : nil, color: PlateColor(place: person.place),
                places: person.places.map { WeekPin.Place(id: $0.dayKey, name: $0.name, isDone: $0.isDone) })
        }
    }
}
