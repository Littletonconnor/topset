import SwiftUI

/// Someone's trophies on shelves, three to a shelf, with what each was won at
/// under it and how many times beside it. It goes over a `Landscape`.
public struct TrophyShelf: View {
    /// One kind of trophy, however many times it was won; an outline with no mark while it is still to win.
    public struct Cup: Identifiable, Equatable, Sendable {
        public let id: String
        let mark: TrophyCup.Mark?
        let name: String
        let count: Int

        public init(id: String, mark: TrophyCup.Mark?, name: String, count: Int) {
            self.id = id
            self.mark = mark
            self.name = name
            self.count = count
        }
    }

    private let cups: [Cup]
    private let light: TrailLight
    private let onOpen: ((String) -> Void)?

    /// Two to a shelf in the largest text, so names fit.
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter onOpen: opens a trophy's story by its id; nil on a friend's shelf.
    public init(_ cups: [Cup], light: TrailLight, onOpen: ((String) -> Void)? = nil) {
        self.cups = cups
        self.light = light
        self.onOpen = onOpen
    }

    public var body: some View {
        let across = typeSize.isAccessibilitySize ? 2 : 3
        VStack(spacing: Space.s6) {
            ForEach(Array(stride(from: 0, to: cups.count, by: across)), id: \.self) { start in
                shelf(cups[start..<min(start + across, cups.count)], across: across)
            }
        }
    }

    private func shelf(_ row: ArraySlice<Cup>, across: Int) -> some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(row) { cup in
                if let onOpen {
                    Button {
                        onOpen(cup.id)
                    } label: {
                        place(cup)
                    }
                    .buttonStyle(.plain)
                } else {
                    place(cup)
                }
            }
            ForEach(row.count..<across, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
        }
        .background(alignment: .top) { board.padding(.top, Self.cup * TrophyCup.tall) }
    }

    private static let cup: CGFloat = 90

    private var board: some View {
        RoundedRectangle(cornerRadius: 9)
            .fill(LinearGradient(colors: Array(light.stand.prefix(2)), startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .top) {
                Capsule().fill(light.rim).frame(height: 2).padding(.horizontal, Space.s1)
            }
            .shadow(color: light.shadow.opacity(0.28), radius: 9, y: 8)
    }

    private func place(_ cup: Cup) -> some View {
        VStack(spacing: 0) {
            TrophyCup(cup.mark).frame(width: Self.cup, height: Self.cup * TrophyCup.tall)
                .overlay(alignment: .bottomTrailing) {
                    if cup.count > 1 { times(cup.count).offset(x: Space.s2, y: -Space.s2) }
                }
            Text(verbatim: cup.name)
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .maxLines(2)
                .padding(.horizontal, Space.s1)
                .padding(.vertical, Space.s3)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: cup.name))
        .accessibilityValue(times(won: cup.count))
    }

    private func times(won count: Int) -> Text {
        switch count {
        case 0: Text("Still to win")
        case 1: Text("Won once")
        default: Text("Won \(count) times")
        }
    }

    private func times(_ count: Int) -> some View {
        Text(verbatim: "×\(count)")
            .font(.topsetFootnote.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(TrailLight.day.ink)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, Space.s2)
            .frame(minWidth: 28, minHeight: 28)
            .background(.white, in: .capsule)
            .shadow(color: light.shadow.opacity(0.3), radius: 3, y: 2)
    }
}

#Preview {
    TrophyShelf(
        [
            .init(id: "1", mark: .init("trophy", color: .red), name: "Tug of war", count: 3),
            .init(id: "2", mark: .init("figure.run", color: .green), name: "Walks and runs", count: 1),
        ], light: .day
    )
    .padding()
    .background { Landscape(light: .day, stage: .init(foot: 60)) }
}
