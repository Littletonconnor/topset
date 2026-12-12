import Contracts
import Testing

@testable import Home

@Suite("Home grid rows")
struct HomeGridRowsTests {
    static func small(_ id: String) -> HomeItemRecord { .widget(id: id, size: .small, widget: .init(type: .week)) }
    static func medium(_ id: String) -> HomeItemRecord {
        .widget(id: id, size: .medium, widget: .init(type: .calendar))
    }

    @Test("two smalls share a row; a medium takes its own")
    func packs() {
        let rows = HomeGridRows.rows([Self.small("a"), Self.small("b"), Self.medium("c"), Self.small("d")])
        #expect(rows.map { $0.items.map(\.id) } == [["a", "b"], ["c"], ["d"]])
    }

    @Test("a small before a medium sits alone on the left")
    func lonelySmall() {
        let rows = HomeGridRows.rows([Self.small("a"), Self.medium("b"), Self.small("c"), Self.small("d")])
        #expect(rows.map { $0.items.map(\.id) } == [["a"], ["b"], ["c", "d"]])
    }

    @Test("moving puts the item before its target, or last")
    func moves() {
        let items = [Self.small("a"), Self.small("b"), Self.medium("c")]
        #expect(HomeGridRows.move("c", before: "a", in: items).map(\.id) == ["c", "a", "b"])
        #expect(HomeGridRows.move("a", before: nil, in: items).map(\.id) == ["b", "c", "a"])
    }

    @Test("shifting moves one place and stops at either end")
    func shifts() {
        let items = [Self.small("a"), Self.small("b"), Self.medium("c")]
        #expect(HomeGridRows.shift("b", by: -1, in: items).map(\.id) == ["b", "a", "c"])
        #expect(HomeGridRows.shift("c", by: 1, in: items).map(\.id) == ["a", "b", "c"])
    }
}
