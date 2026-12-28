import Foundation
import Observation
import SwiftData

/// Whether the workout on screen is really on the phone. A save fails when the iPhone is out of space: everything
/// logged since the last good one is only in memory, so the workout says so until a save goes through. Each save
/// writes all of it, so the next set logged tries again too.
@MainActor
@Observable
public final class SaveWatch {
    public static let shared = SaveWatch()

    /// The last save failed: what was logged since is gone if Topset closes.
    public private(set) var isUnsaved = false

    init() {}

    /// Saves, and remembers whether it went through.
    @discardableResult
    func save(_ write: () throws -> Void) -> Bool {
        do {
            try write()
        } catch {
            Diagnostics.report(error, area: "workout-log.save")
            isUnsaved = true
            return false
        }
        if isUnsaved {
            isUnsaved = false
            Diagnostics.note("workout saved after a failed save", area: "workout")
        }
        return true
    }

    /// Try again, from the workout. True once everything is on the phone.
    @discardableResult
    public func tryAgain(_ context: ModelContext) -> Bool { save { try context.save() } }
}
