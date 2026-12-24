import DesignSystem
import Foundation
import Store
import SwiftUI

/// Waiting on you: everything that needs the lifter's answer, in one list
/// under Today's card. A check-in, a lighter week, an AI's drafts, and what a
/// friend asked. Three rows show and a tap shows the rest, so a busy day never
/// buries what is under it. Home leaves the section out with nothing waiting.
struct WaitingSection: View {
    /// Rows before Show more takes over.
    static let shown = 3

    let items: [WaitingItem]

    @State private var showsAll = false

    /// How many rows Show more holds back.
    static func hidden(of count: Int, showsAll: Bool) -> Int {
        showsAll ? 0 : max(0, count - shown)
    }

    var body: some View {
        if !items.isEmpty {
            let hidden = Self.hidden(of: items.count, showsAll: showsAll)
            TitledSection("Waiting on you") {
                VStack(spacing: 0) {
                    ForEach(items.dropLast(hidden)) { item in
                        if item.id != items.first?.id { divider }
                        WaitingRow(item)
                    }
                    if hidden > 0 {
                        divider
                        Button {
                            Motion.animate(.layout) { showsAll = true }
                        } label: {
                            Text("Show \(hidden) more").font(.topsetCallout.weight(.semibold)).foregroundStyle(.tint)
                                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
        }
    }

    /// Starts under the words, past the mark.
    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4 + WaitingRow.mark + Space.s3)
    }
}

extension WaitingItem {
    /// A week's check-in. Last week's waits until it is opened or a week has
    /// passed; in a block's last week it is that week's, which holds the next
    /// block, and says so.
    static func checkIn(_ checkIn: WeeklyCheckIn, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "check-in",
            title: checkIn.isLastWeek
                ? String(localized: "Block \(checkIn.block) check-in")
                : String(localized: "Week \(checkIn.week) check-in"),
            detail: detail(checkIn.verdict, isLastWeek: checkIn.isLastWeek),
            button: checkIn.isLastWeek ? String(localized: "Plan") : String(localized: "Read"),
            mark: symbol("checklist"), open: open)
    }

    /// A lighter week to take after two lifts stalled.
    static func lighterWeek(_ offer: EarlyDeload, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "lighter-week", title: String(localized: "Take a lighter week"), detail: offer.headline,
            button: String(localized: "See"), mark: symbol("arrow.down.right"), open: open)
    }

    /// An AI's draft: its name, who wrote it and what it is.
    static func draft(_ draft: Proposal, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: draft.id, title: draft.cardTitle, detail: "\(draft.authorName) · \(draft.cardKind)",
            button: String(localized: "Review"),
            mark: AIMark(client: draft.authorName.lowercased(), size: WaitingRow.mark), open: open)
    }

    /// "2 of 4 days", and in a block's last week what the row is for: "4 of 4 days · next block ready to plan".
    static func detail(_ verdict: String, isLastWeek: Bool) -> String {
        isLastWeek ? String(localized: "\(verdict) · next block ready to plan") : verdict
    }

    private static func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.topsetSymbolCard)
            .foregroundStyle(Palette.ink2)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
