import SwiftData

extension PersistentModel {
    /// Deleted, saved or not yet: its values can't be read any more, so ask
    /// this first of a row held onto while the lifter can delete it, as an
    /// Undo or the keypad does.
    public var isGone: Bool { isDeleted || modelContext == nil }
}
