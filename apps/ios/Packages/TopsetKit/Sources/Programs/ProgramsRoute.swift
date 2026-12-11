import Foundation
import Contracts

/// Where Programs asks to go. Features never import each other, so Programs
/// names a destination and `AppFeature` decides what opens.
public enum ProgramsRoute: Equatable, Sendable {
    /// An AI's draft, on its review screen.
    case review(proposalID: String)
    /// An exercise's history and chart.
    case exercise(id: String)
    /// Start a workout from a program day.
    case startDay(ProgramDay)
}
