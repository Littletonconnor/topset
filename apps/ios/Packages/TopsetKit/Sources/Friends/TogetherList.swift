import DesignSystem
import Store
import SwiftUI

/// The week with friends at the largest text sizes: the pins small, then every workout by name with the faces
/// of whoever has done it.
struct TogetherList: View {
    let week: TogetherWeek
    let action: TogetherAction?
    let onOpen: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text(verbatim: TogetherText.title(week)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: TogetherText.program(week)).font(.topsetBody).foregroundStyle(Palette.ink2)
                WeekPins(week.pins, light: TrailLight(at: .now), hasFaces: false)
                    .frame(height: 200)
                    .clipShape(.rect(cornerRadius: Radius.xl))
                VStack(spacing: 0) {
                    ForEach(days) { day in
                        if day.id != days.first?.id { Divider().padding(.leading, Space.s4) }
                        row(day)
                    }
                }
                .cardSurface()
                if case .wait(let words) = action {
                    Text(verbatim: words).font(.topsetBody).foregroundStyle(Palette.ink2)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            if case .start(let name, let start) = action {
                PrimaryButton("Start \(name)", systemImage: "play.fill", action: start)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
    }

    /// Every workout of the week once, the lifter's own order first.
    private var days: [TogetherWeek.Place] {
        var seen = Set<String>()
        return week.people.flatMap(\.places).filter { seen.insert($0.dayKey).inserted }
    }

    private func row(_ day: TogetherWeek.Place) -> some View {
        let people = week.people.filter { person in
            person.places.contains { $0.dayKey == day.dayKey && $0.isDone }
        }
        return Button {
            onOpen(day.dayKey)
        } label: {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if !people.isEmpty {
                    HStack(spacing: Space.s2) {
                        ForEach(people) { person in
                            FriendFace(
                                id: person.id, name: person.name ?? "", me: person.isMe, size: 44,
                                color: PlateColor(place: person.place))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(people.isEmpty)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: day.name))
        .accessibilityValue(
            people.isEmpty
                ? Text("To do")
                : Text("Done by \(people.map { $0.name ?? String(localized: "you") }.formatted(.list(type: .and)))")
        )
        .accessibilityAddTraits(.isButton)
    }
}
