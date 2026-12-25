import SwiftUI

/// One thing waiting for the lifter's answer on Today: how last week went, an AI's
/// draft, a race to answer. Each feature makes its own, and Home lists them
/// together, so every one reads and works the same way.
public struct WaitingItem: Identifiable {
    public let id: String
    public let title: String
    public let detail: String
    /// The pill's one word: "See", "Review", "Answer".
    public let button: String
    let mark: AnyView
    /// A plain no beside a question's pill.
    let decline: Decline?
    let open: () -> Void
    /// What a tap on the row opens, when its pill does the thing at once.
    let more: (() -> Void)?

    /// A no that is worth a tap of its own: "No", and what it does.
    public struct Decline {
        let title: String
        let action: () -> Void

        public init(_ title: String, action: @escaping () -> Void) {
            self.title = title
            self.action = action
        }
    }

    /// - Parameter mark: who or what it is from, drawn at `WaitingRow.mark` points square.
    public init(
        id: String, title: String, detail: String, button: String, mark: some View, decline: Decline? = nil,
        more: (() -> Void)? = nil, open: @escaping () -> Void
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.button = button
        self.open = open
        self.more = more
        self.mark = AnyView(mark)
        self.decline = decline
    }
}

/// A `WaitingItem` as a row: its mark, what it is, one line under it and one
/// pill. Tapping anywhere on the row does what the pill does, or opens every
/// choice when the pill answers at once.
public struct WaitingRow: View {
    /// The mark's side, so every row's words line up.
    public static let mark: CGFloat = 36

    private let item: WaitingItem

    public init(_ item: WaitingItem) {
        self.item = item
    }

    /// At the accessibility text sizes the button moves under the words.
    @Environment(\.dynamicTypeSize) private var typeSize
    private var stacked: Bool { typeSize.isAccessibilitySize }

    public var body: some View {
        let layout =
            stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
            : AnyLayout(HStackLayout(spacing: Space.s3))
        layout {
            HStack(spacing: Space.s3) {
                item.mark.frame(width: Self.mark, height: Self.mark).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: item.title).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                    Text(verbatim: item.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            if !stacked { Spacer(minLength: Space.s2) }
            HStack(spacing: Space.s2) {
                Button(item.button, action: item.open).buttonStyle(.pillProminent)
                if let decline = item.decline { Button(decline.title, action: decline.action).buttonStyle(.pill) }
            }
        }
        .padding(.vertical, stacked ? Space.s4 : Space.s2)
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .onTapGesture(perform: item.more ?? item.open)
        // One element: the row reads as its text, and its buttons are its actions.
        .accessibilityElement(children: .combine)
        .accessibilityActions {
            if let more = item.more { Button("All choices", action: more) }
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        WaitingRow(
            WaitingItem(
                id: "1", title: "How week 3 went", detail: "4 of 4 workouts · 1 suggestion", button: "See",
                mark: Image(systemName: "calendar")
            ) {})
        WaitingRow(
            WaitingItem(
                id: "2", title: "A new program", detail: "Claude · new program", button: "Review",
                mark: AIMark(client: "claude", size: WaitingRow.mark)
            ) {})
    }
    .cardSurface()
    .padding()
    .background(Palette.bg)
}
