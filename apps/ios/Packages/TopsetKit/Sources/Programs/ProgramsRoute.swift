import Contracts
import Foundation

/// Where Programs asks to go. Features never import each other, so Programs
/// names a destination and `AppFeature` decides what opens.
public enum ProgramsRoute: Equatable, Sendable {
    /// An AI's draft, on its review screen.
    case review(proposalID: String)
    /// An exercise's history and chart.
    case exercise(id: String)
    /// Connect an AI, from Ask your AI before one is connected.
    case connectAI
    /// Start a workout from a program day.
    case startDay(ProgramDay)
    /// Start a run, a class or any other cardio.
    case trackRun
}
