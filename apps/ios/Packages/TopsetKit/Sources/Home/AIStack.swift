import Contracts
import DesignSystem
import Store
import SwiftUI

/// Where every connected AI's findings land: at most three, the top one
/// showing and the others a swipe away. With nothing to say it stays quiet,
/// (Home leaves it out until there is a finding, and shows it only while
/// editing), and with no AI connected it offers to connect one; Home is
/// complete either way.
struct AIStack: View {
    let insights: [HomeInsight]
    let size: WidgetSizeClass
    let hasAI: Bool
    let handlers: InsightHandlers
    @State private var page: String?

    var body: some View {
        if insights.isEmpty {
            WidgetTile(label: "Your AI", systemImage: "sparkles", tint: Palette.dataSleep, size: size) {
                EmptyWidgetBody(
                    sentence: hasAI
                        ? "Nothing new. Your AI posts here when it finds something in your training."
                        : "Connect Claude or ChatGPT to get findings about your training here.",
                    fix: hasAI ? nil : ("Connect your AI", handlers.connectAI), outline: false)
            }
        } else {
            ScrollView(.horizontal) {
                LazyHStack(spacing: Space.s3) {
                    ForEach(insights) { insight in
                        if let record = insight.record {
                            card(insight, record).containerRelativeFrame(.horizontal)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .scrollPosition(id: $page)
            .overlay(alignment: .bottom) { if insights.count > 1 { dots } }
        }
    }

    private func card(_ insight: HomeInsight, _ record: InsightRecord) -> some View {
        InsightCard(
            insight: insight, record: record, size: size,
            onOpen: { handlers.open(insight) },
            onAction: { handlers.act(insight, $0) },
            onAnswer: { handlers.answer(insight, $0) }
        )
        .contextMenu { InsightMenu(insight: insight, handlers: handlers) }
        .onAppear { handlers.seen(insight) }
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(insights) { insight in
                Circle().fill(insight.id == (page ?? insights.first?.id) ? Palette.ink : Palette.ink3)
                    .frame(width: 6, height: 6)
            }
        }
        .padding(.bottom, -Space.s3)
        .accessibilityHidden(true)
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
        Button("Not now", glyph: "clock") { handlers.notNow(insight) }
        Button(insight.pinned ? "Unpin" : "Pin to Home", glyph: insight.pinned ? "pin.slash" : "pin") {
            handlers.pin(insight, !insight.pinned)
        }
        Button("Show less like this", glyph: "hand.thumbsdown") { handlers.showLess(insight) }
        Button("Dismiss", glyph: "xmark.circle", role: .destructive) { handlers.dismiss(insight) }
    }
}
