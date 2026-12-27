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
private final class SaveCount: Sendable {
    static let shared = SaveCount()

    private let count = Mutex(0)
    private let observers = Mutex<[any NSObjectProtocol]>([])

    var value: Int { count.withLock { $0 } }

    private init() {
        for name in [ModelContext.didSave, UserDefaults.didChangeNotification] {
            // On whichever thread saved.
            observers.withLock {
                $0.append(
                    NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                        self?.count.withLock { $0 += 1 }
                    })
            }
        }
    }
}
