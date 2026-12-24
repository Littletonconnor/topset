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

/// Screens pushed from the Programs tab that are not a program.
enum ProgramsPath: Hashable {
    case library
    case changeLog
}
