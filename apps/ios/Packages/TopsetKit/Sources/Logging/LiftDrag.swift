import Foundation

/// What a drag on the live workout carries: one lift, or a whole lift or
/// superset, by the id of one of its lifts.
enum LiftDrag {
    static func lift(_ id: String) -> String { "lift:\(id)" }
    static func block(_ id: String) -> String { "block:\(id)" }

    /// The lift's id, and whether the whole superset moves with it.
    static func parse(_ item: String) -> (id: String, wholeSuperset: Bool)? {
        if item.hasPrefix("block:") { return (String(item.dropFirst(6)), true) }
        if item.hasPrefix("lift:") { return (String(item.dropFirst(5)), false) }
        return nil
    }
}
