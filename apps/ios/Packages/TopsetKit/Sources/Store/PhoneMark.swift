import Foundation
import SwiftData
import Synchronization

/// What the phone held when a screen worked something out: the screen's own
/// inputs, and how many times the database or the settings had been saved.
/// SwiftUI runs a tab's `.task` again on every return to it, so a screen keeps
/// the mark of its last run and does nothing while the next one is equal.
public struct PhoneMark: Equatable, Sendable {
    let inputs: Int
    let saves: Int

    /// Take it before reading: a save while the work runs makes the next mark differ.
    public init(_ inputs: some Hashable) {
        self.inputs = inputs.hashValue
        saves = SaveCount.shared.value
    }
}

/// Counts every save on this phone, from any context, and every settings
/// change. It starts counting the first time a mark is taken, and lives as long as the app.
private final class SaveCount: NSObject, Sendable {
    static let shared = SaveCount()

    private let count = Mutex(0)

    var value: Int { count.withLock { $0 } }

    override private init() {
        super.init()
        for name in [ModelContext.didSave, UserDefaults.didChangeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(saved), name: name, object: nil)
        }
    }

    /// On whichever thread saved.
    @objc private func saved() { count.withLock { $0 += 1 } }
}
