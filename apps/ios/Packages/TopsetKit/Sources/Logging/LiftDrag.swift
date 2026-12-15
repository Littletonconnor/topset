import Foundation

/// What a drag on the live workout carries: a whole lift or superset from
/// the strip, by the id of its first lift; or one set, by its id.
enum LiftDrag {
    static func block(_ id: String) -> String { "block:\(id)" }
    static func set(_ id: String) -> String { "set:\(id)" }

    /// The set a drag carries, or nil for a lift or anything else.
    static func setID(_ item: String) -> String? {
        item.hasPrefix("set:") ? String(item.dropFirst(4)) : nil
    }
}
