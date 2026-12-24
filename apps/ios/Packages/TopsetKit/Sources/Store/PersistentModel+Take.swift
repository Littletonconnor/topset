import SwiftData

extension PersistentModel {
    /// Sets a field only when the value is different. Writing the same value
    /// back still marks the row changed, so its save redraws every screen that
    /// reads it; sync takes most rows unchanged, once a minute.
    func take<Value: Equatable>(_ value: Value, at field: ReferenceWritableKeyPath<Self, Value>) {
        if self[keyPath: field] != value { self[keyPath: field] = value }
    }
}
