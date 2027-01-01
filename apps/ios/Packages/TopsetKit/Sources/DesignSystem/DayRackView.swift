import SwiftUI

/// Draws a `DayRack`, its words on its steel. A tap on a person's shelf opens them.
struct DayRackView: View {
    let rack: DayRack
    let light: TrailLight
    var opens: KettlebellRack.Opens?

    var body: some View {
        GeometryReader { proxy in
            let shape = DayRackShape(
                width: proxy.size.width, columns: rack.days.count, shelves: rack.shelves.count,
                hasFaces: rack.hasFaces)
            ZStack(alignment: .topLeading) {
                Arriving { progress in
                    Canvas { context, _ in
                        DayRackPainter(shape: shape, rack: rack, light: light, progress: progress).paint(in: context)
                    }
                }
                .accessibilityHidden(true)
                columns(shape) { word(rack.days[$0], isNow: rack.now == .column($0), isStrong: true) }
                    .frame(height: DayRackShape.beam)
                    .offset(y: shape.beamTop + 3)
                    .accessibilityHidden(true)
                ForEach(Array(rack.shelves.enumerated()), id: \.element.id) { index, shelf in
                    row(shelf, shape: shape)
                        .frame(width: proxy.size.width, height: shape.step, alignment: .bottom)
                        .offset(y: shape.top(index) + DayRackShape.front + 3 - shape.step)
                }
            }
        }
        .frame(height: rack.height)
        // Words on steel; the page's own say the same at the largest text.
        .inFixedShape()
        .modifier(OneSentence(words: rack.spoken))
    }

    private func columns(_ shape: DayRackShape, @ViewBuilder _ word: @escaping (Int) -> some View) -> some View {
        HStack(spacing: 0) {
            ForEach(rack.days.indices, id: \.self) { day in
                word(day).frame(width: shape.column)
            }
        }
        .padding(.leading, shape.across(0) - shape.column / 2)
        // Held to the leading edge, so no frame around the row centres its words off their columns.
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func word(_ words: String, isNow: Bool, isStrong: Bool) -> some View {
        Text(verbatim: words)
            .font(.system(size: 13, weight: isNow ? .bold : isStrong ? .semibold : .regular))
            .monospacedDigit()
            .foregroundStyle(isNow ? Color.black : .white.opacity(isStrong ? 1 : 0.72))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, isNow ? 3 : 0)
            .frame(minWidth: isNow ? 26 : 0, minHeight: 15)
            .background(isNow ? Color.white : .clear, in: .capsule)
            // A little of the next column's room, which "Today" needs in whole letters.
            .padding(.horizontal, isNow ? -2 : 0)
    }

    @ViewBuilder
    private func row(_ shelf: DayRack.Shelf, shape: DayRackShape) -> some View {
        switch shelf.front {
        case .dates(let dates, let names):
            columns(shape) { day in
                if let date = dates[day] {
                    word(names[day] ?? "\(date)", isNow: rack.now == .date(date), isStrong: shelf.trained.contains(day))
                } else {
                    Color.clear.frame(height: 1)
                }
            }
            .frame(height: DayRackShape.front)
        case .person(let name, let owner):
            person(shelf, name: name, owner: owner)
        }
    }

    @ViewBuilder
    private func person(_ shelf: DayRack.Shelf, name: String, owner: DayRack.Owner) -> some View {
        let words = words(shelf, name: name, owner: owner)
        switch owner.isMe ? nil : opens {
        case .tap(let open):
            Button {
                open(shelf.id)
            } label: {
                words
            }
            .buttonStyle(.plain)
        case .page(let value): link(value(shelf.id), words)
        case nil: words
        }
    }

    /// Erased, because the rack never learns the value's type.
    private func link(_ value: some Hashable, _ words: some View) -> AnyView {
        AnyView(NavigationLink(value: value) { words }.buttonStyle(.plain))
    }

    private func words(_ shelf: DayRack.Shelf, name: String, owner: DayRack.Owner) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            FriendFace(
                id: owner.id, name: owner.fullName ?? name, me: owner.isMe, size: DayRackShape.face, color: shelf.color
            )
            .padding(.leading, Space.s2)
            .padding(.bottom, 2)
            Text(verbatim: name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1).inFixedShape()
                .padding(.horizontal, Space.s2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: DayRackShape.front)
        }
        .padding(.horizontal, KettlebellRackShape.margin)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityValue(Text(verbatim: shelf.spoken))
    }
}

/// Reads a picture out as one sentence, when it has one.
private struct OneSentence: ViewModifier {
    let words: String?

    func body(content: Content) -> some View {
        if let words {
            content.accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: words))
        } else {
            content
        }
    }
}

#Preview {
    let people = [
        ("You", PlateColor.blue, Set([0, 1, 2, 4, 5, 6])), ("Justin", .yellow, [0, 1, 3]), ("Zoe", .red, [6]),
    ]
    VStack(spacing: 0) {
        DayRackView(
            rack: DayRack(
                days: ["Wed", "Thu", "Fri", "Sat", "Sun", "Mon", "Today"],
                shelves: people.map { name, color, days in
                    .init(
                        id: name, front: .person(name: name, owner: .init(id: name, isMe: name == "You")),
                        trained: days, color: color, spoken: "")
                }, now: .column(6)), light: .day)
        DayRackView(
            rack: DayRack(
                days: ["M", "T", "W", "T", "F", "S", "S"],
                shelves: (0..<5).map { week in
                    let dates = (0..<7).map { week * 7 + $0 }.map { (1...31).contains($0) ? $0 : nil }
                    return .init(
                        id: "\(week)", front: .dates(dates), trained: week > 2 ? [0, 2, 3] : [], color: .blue,
                        spoken: "")
                }, item: .boot, now: .date(30)), light: .day)
    }
    .frame(width: 402)
    .background(Color.cyan)
}
