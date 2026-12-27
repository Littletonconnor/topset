import SwiftUI

/// Waiting on you: everything that needs the lifter's answer, in one list
/// under Today's card, and what friends asked at the top of Friends. Three rows show and a tap shows the rest, so a busy day never
/// buries what is under it. With nothing waiting it isn't there.
public struct WaitingSection: View {
    /// Rows before Show more takes over.
    static let shown = 3

    private let items: [WaitingItem]

    @State private var showsAll = false

    /// How many rows Show more holds back.
    static func hidden(of count: Int, showsAll: Bool) -> Int {
        showsAll ? 0 : max(0, count - shown)
    }

    public init(items: [WaitingItem]) { self.items = items }

    public var body: some View {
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
