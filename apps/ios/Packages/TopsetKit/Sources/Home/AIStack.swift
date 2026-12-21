import Contracts
import DesignSystem
import Store
import SwiftUI

/// Where every connected AI's findings land, stacked like notifications on
/// the Lock Screen: the newest on top, the edges of up to two more under it.
/// Swipe the top one left for Clear and Pin, as in Mail (Options and Clear
/// on iOS 26, as on a notification); clear it and the next one rises, and after the last the
/// stack is gone and Home looks as it does without AI. With nothing to say it
/// stays quiet (Home leaves it out until there is a finding, and shows it
/// only while editing), and with no AI connected it offers to connect one.
struct AIStack: View {
    let insights: [HomeInsight]
    let size: WidgetSizeClass
    let hasAI: Bool
    let handlers: InsightHandlers

    var body: some View {
        if let top = insights.first, let record = top.record {
            ZStack(alignment: .bottom) {
                ForEach(1..<min(insights.count, 3), id: \.self) { depth in
                    StackEdge(depth: depth)
                }
                swipeable(top) {
                    InsightCard(
                        insight: top, record: record, size: size,
                        onOpen: { handlers.open(top) },
                        onAction: { handlers.act(top, $0) },
                        onAnswer: { handlers.answer(top, $0) }
                    )
                    .contextMenu { InsightMenu(insight: top, handlers: handlers) }
                }
                .id(top.id)
                .motionTransition(.fade)
                .onAppear { handlers.seen(top) }
            }
            .padding(.bottom, CGFloat(min(insights.count, 3) - 1) * StackEdge.peek)
            .accessibilityElement(children: .contain)
            .accessibilityHint(insights.count > 1 ? Text("\(insights.count - 1) more under this one") : Text(""))
        } else {
            WidgetTile(label: "Your AI", systemImage: "sparkles", tint: Palette.dataSleep, size: size) {
                EmptyWidgetBody(
                    sentence: hasAI
                        ? "Nothing new. Your AI posts here when it finds something in your training."
                        : "Connect Claude or ChatGPT to get findings about your training here.",
                    fix: hasAI ? nil : ("Connect your AI", handlers.connectAI), outline: false)
            }
        }
    }
}

extension AIStack {
    /// The top finding swipes left for Clear and Pin: the system's swipe on
    /// iOS 27, where Home holds its swipes; on iOS 26, the card slides over
    /// Options and Clear.
    @ViewBuilder
    fileprivate func swipeable(_ top: HomeInsight, @ViewBuilder card: @escaping () -> some View) -> some View {
        if #available(iOS 27, *) {
            card()
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button("Clear", systemImage: "xmark", role: .destructive) { handlers.dismiss(top) }
                    Button(top.pinned ? "Unpin" : "Pin", systemImage: top.pinned ? "pin.slash" : "pin") {
                        handlers.pin(top, !top.pinned)
                    }
                }
        } else {
            SwipeToClear(
                clear: { handlers.dismiss(top) },
                options: { InsightMenu(insight: top, handlers: handlers) },
                card: card)
        }
    }
}

/// The edge of a finding waiting under the top one.
private struct StackEdge: View {
    let depth: Int
    /// How far each edge shows below the one above it.
    static let peek: CGFloat = 7

    var body: some View {
        UnevenRoundedRectangle(
            bottomLeadingRadius: Radius.xl, bottomTrailingRadius: Radius.xl, style: .continuous
        )
        .fill(Palette.surface1)
        .opacity(depth == 1 ? 0.7 : 0.4)
        .frame(height: 32)
        .padding(.horizontal, CGFloat(depth) * Space.s3)
        .offset(y: CGFloat(depth) * Self.peek)
        .accessibilityHidden(true)
    }
}

/// On iOS 26, a card that slides left to show Options and Clear behind it, like an
/// iPhone notification. It scrolls sideways rather than reading a drag, so the
/// page above it still scrolls up and down as usual.
private struct SwipeToClear<Card: View, Options: View>: View {
    let clear: () -> Void
    @ViewBuilder let options: () -> Options
    @ViewBuilder let card: () -> Card

    /// Each button behind the card.
    private static var buttonWidth: CGFloat { 72 }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s2) {
                card().containerRelativeFrame(.horizontal)
                MoreMenu(placement: .swipeAction, width: Self.buttonWidth) { options() }
                Button(action: clear) {
                    VStack(spacing: Space.s1) {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .frame(width: 36, height: 36)
                            .background(Palette.fillControl, in: .circle)
                        Text("Clear").font(.topsetFootnote.weight(.semibold))
                    }
                    .foregroundStyle(Palette.ink)
                    .frame(width: Self.buttonWidth)
                    .frame(maxHeight: .infinity)
                    .cardSurface()
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            // The buttons stand as tall as the card.
            .fixedSize(horizontal: false, vertical: true)
        }
        .scrollTargetBehavior(RevealBehavior())
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .accessibilityAction(named: Text("Clear"), clear)
    }
}

/// Rests a swiped card either closed or fully open, never halfway.
private struct RevealBehavior: ScrollTargetBehavior {
    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let open = max(0, context.contentSize.width - context.containerSize.width)
        let flung = context.velocity.dx
        let opening = flung == 0 ? target.rect.minX > open / 2 : flung > 0
        target.rect.origin.x = opening ? open : 0
    }
}

/// What a tap on an insight does, handed down from Home.
struct InsightHandlers {
    let open: (HomeInsight) -> Void
    let act: (HomeInsight, InsightActionRecord) -> Void
    let answer: (HomeInsight, String) -> Void
    let seen: (HomeInsight) -> Void
    let notNow: (HomeInsight) -> Void
    let pin: (HomeInsight, Bool) -> Void
    let showLess: (HomeInsight) -> Void
    let dismiss: (HomeInsight) -> Void
    let connectAI: () -> Void
    /// The AI that wrote it can take a prompt from the phone.
    let canAsk: (HomeInsight) -> Bool
    /// Opens the author's app with the finding prefilled.
    let ask: (HomeInsight) -> Void
    /// One lift on one day ("2026-12-14"), from the sessions behind a finding.
    let openDay: (_ exerciseID: String, _ day: String) -> Void
}

/// The long-press menu on an insight: the lifter's controls over what their AI shows.
struct InsightMenu: View {
    let insight: HomeInsight
    let handlers: InsightHandlers

    var body: some View {
        Button("Not now", systemImage: "clock") { handlers.notNow(insight) }
        Button(insight.pinned ? "Unpin" : "Pin to Today", systemImage: insight.pinned ? "pin.slash" : "pin") {
            handlers.pin(insight, !insight.pinned)
        }
        Button("Show less like this", systemImage: "hand.thumbsdown") { handlers.showLess(insight) }
        Button("Dismiss", systemImage: "xmark.circle", role: .destructive) { handlers.dismiss(insight) }
    }
}
