import DesignSystem
import Store
import SwiftUI

/// One lift's page, scrolling up and down under the strip. Logging a set
/// slides its line up under the picture, so the next set's check lands where
/// the last one was.
struct LiftScroll<Content: View>: View {
    /// The set the keypad types into.
    let typingID: WorkoutSet.ID?
    /// The first set still to do, which the guide scrolls to.
    let firstToLog: WorkoutSet.ID?
    /// The message over the page's foot that says Topset changed the sets to come.
    let changeID: ToastMessage.ID?
    let putKeypadAway: () -> Void
    @ViewBuilder let content: Content

    @State private var place = CheckPlace()
    /// Room under the page, as tall as the lines logged above the card, so it can scroll that far.
    @State private var room: CGFloat = 0
    /// What a message of two lines covers, with the gap under it.
    @ScaledMetric(relativeTo: .headline) private var messageHeight: CGFloat = 76

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                content
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s8 + room)
                    // A tap on the page, off any field or button, puts the keypad away.
                    .contentShape(.rect)
                    .onTapGesture { putKeypadAway() }
                    .environment(
                        \.setCardMoves,
                        SetCardMoves(place: place, typingID: typingID) { keep($0, at: $1, proxy) })
            }
            .scrollIndicators(.hidden)
            .onGeometryChange(for: CheckPlace.Span.self) {
                CheckPlace.Span($0)
            } action: {
                place.page = $0
            }
            // Scrolling the page puts the keypad away, as Messages does with its keyboard.
            .onScrollPhaseChange { _, phase in
                guard phase == .interacting else { return }
                place.letGo()
                putKeypadAway()
            }
            // Content passing under the strip stops at a crisp edge instead of showing through.
            .scrollEdgeEffectStyle(.hard, for: .top)
            // The set being typed stays in sight above the keypad, as a text
            // field does above the keyboard: when the keypad opens on a set or
            // moves to another, and again once the keypad has risen.
            .onChange(of: typingID) { showTypedSet(proxy) }
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentInsets.bottom) { was, now in
                if now > was { showTypedSet(proxy) } else { uncover(proxy) }
            }
            .onChange(of: changeID) {
                place.covered = changeID == nil ? 0 : messageHeight
                uncover(proxy)
            }
            // The check is at the foot of the set's card.
            .practiceScroll(to: .logSet) {
                if let firstToLog { proxy.scrollTo(firstToLog, anchor: .bottom) }
            }
        }
    }

    /// Scrolls the page the least it takes to show the whole card of the set
    /// being typed; a card already in sight stays where it is.
    private func showTypedSet(_ proxy: ScrollViewProxy) {
        guard let typingID else { return }
        Motion.animate(.scroll) { proxy.scrollTo(typingID) }
    }

    /// Puts a new set's card where the last one's was. Not while the keypad
    /// is up: `showTypedSet` keeps that card in sight.
    private func keep(_ setID: WorkoutSet.ID, at span: CheckPlace.Span, _ proxy: ScrollViewProxy) {
        guard typingID == nil else { return place.typing() }
        guard let move = place.moved(setID, to: span) else { return }
        slide(setID, by: move, proxy)
    }

    /// Lifts the set Topset just changed off the message that says so. The
    /// keypad has gone by then, and the page may still be growing back.
    private func uncover(_ proxy: ScrollViewProxy) {
        guard typingID == nil, let firstToLog, let move = place.uncover() else { return }
        slide(firstToLog, by: move, proxy)
    }

    private func slide(_ setID: WorkoutSet.ID, by move: CheckPlace.Move, _ proxy: ScrollViewProxy) {
        room = min(max(0, room + move.shift), place.page.height / 2)
        Motion.animate(.scroll) { proxy.scrollTo(setID, anchor: UnitPoint(x: 0.5, y: move.anchor)) }
    }
}

extension CheckPlace.Span {
    nonisolated init(_ proxy: GeometryProxy) {
        let frame = proxy.frame(in: .global)
        self.init(top: frame.minY, height: frame.height)
    }
}

/// Hears where the open set's card is drawn, whenever it moves. The same on the
/// same page with the same set being typed, so the cards redraw only when one of those changes.
nonisolated struct SetCardMoves: Equatable {
    let place: CheckPlace
    let typingID: WorkoutSet.ID?
    let heard: @MainActor (WorkoutSet.ID, CheckPlace.Span) -> Void

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.place === rhs.place && lhs.typingID == rhs.typingID }
}

extension EnvironmentValues {
    /// What a lift's page listens with; nil outside one.
    @Entry var setCardMoves: SetCardMoves?
}
