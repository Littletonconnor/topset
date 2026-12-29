import Foundation
import Store
import SwiftData

/// The running program opened on one of its weeks. Its own id, so asking for the same week again opens it anew.
struct OpenedWeek: Hashable {
    let program: Program
    let week: Int
    private let id = UUID()

    init(program: Program, week: Int) {
        self.program = program
        self.week = week
    }
}

/// Screens pushed from the Train tab that are not a program.
enum ProgramsPath: Hashable {
    case library
    case changeLog
    /// The running program's week with the friends on it.
    case together
    /// The lifter's own trail to their weekly cardio target.
    case cardioTarget
    /// A phase, from another's page, on one of its weeks.
    case phase(OpenedWeek)
    /// A program's versions.
    case versions(Program)
}
