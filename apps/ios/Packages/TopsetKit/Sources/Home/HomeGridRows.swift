import Contracts

/// Home's two-column grid as rows: two small items share a row, and a medium
/// or large item takes one alone. A small item with no small neighbour sits
/// on the left of its row, as on the iPhone Home Screen.
enum HomeGridRows {
    struct Row: Equatable, Identifiable {
        let items: [HomeItemRecord]
        var id: String { items.map(\.id).joined(separator: "+") }
    }

    static func rows(_ items: [HomeItemRecord]) -> [Row] {
        var rows: [Row] = []
        var pending: HomeItemRecord?
        for item in items {
            if item.size == .small {
                if let left = pending {
                    rows.append(Row(items: [left, item]))
                    pending = nil
                } else {
                    pending = item
                }
                continue
            }
            if let left = pending {
                rows.append(Row(items: [left]))
                pending = nil
            }
            rows.append(Row(items: [item]))
        }
        if let left = pending { rows.append(Row(items: [left])) }
        return rows
    }

    /// Moves the item `id` one place earlier (negative) or later (positive), within the list.
    static func shift(_ id: String, by step: Int, in items: [HomeItemRecord]) -> [HomeItemRecord] {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return items }
        let target = min(max(index + step, 0), items.count - 1)
        var result = items
        result.swapAt(index, target)
        return result
    }

    /// Moves the item `id` to just before `target`, or to the end without one.
    static func move(_ id: String, before target: String?, in items: [HomeItemRecord]) -> [HomeItemRecord] {
        guard let moving = items.first(where: { $0.id == id }), id != target else { return items }
        var result = items.filter { $0.id != id }
        let index = target.flatMap { target in result.firstIndex { $0.id == target } } ?? result.endIndex
        result.insert(moving, at: index)
        return result
    }
}
