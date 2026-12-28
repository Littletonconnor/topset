import Contracts
import Foundation
import SwiftData

/// A program of several phases is several programs under one name, in order:
/// each has its own weeks, days, versions and history.
extension Program {
    /// Which phase of a longer program this is; nil for a program with one.
    public var phase: ProgramPhase? {
        get {
            guard let phaseSeries, let phaseNumber, let phaseCount, let phaseName else { return nil }
            return ProgramPhase(seriesID: phaseSeries, number: phaseNumber, of: phaseCount, name: phaseName)
        }
        set {
            phaseSeries = newValue?.seriesID
            phaseNumber = newValue?.number
            phaseCount = newValue?.of
            phaseName = newValue?.name
        }
    }

    /// A later phase stopped with the one before it, ahead of its own first day.
    public var neverRan: Bool {
        guard (phaseNumber ?? 1) > 1, status == .inactive, let endedAt else { return false }
        return LocalDate.string(for: endedAt) < startedOn
    }

    /// A later phase the lifter hasn't come to: its program's page lists it, and no list of programs does.
    public var isOnlyAhead: Bool { neverRan || (status == .waiting && (phaseNumber ?? 1) > 1) }

    /// "Winter Strength, Heavier" for a phase, wherever programs are listed.
    public var fullName: String { phaseName.map { "\(name), \($0)" } ?? name }
}

extension ModelContext {
    /// Every phase of the program, itself included, in order; empty for a program with one.
    func phases(of program: Program) -> [Program] {
        guard let series = program.phaseSeries else { return [] }
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.phaseSeries == series }, sortBy: [SortDescriptor(\.phaseNumber)])
        return Diagnostics.attempt { try fetch(descriptor) } ?? []
    }

    /// The phases after the program's own.
    func laterPhases(of program: Program) -> [Program] {
        guard let number = program.phaseNumber else { return [] }
        return phases(of: program).filter { ($0.phaseNumber ?? 0) > number }
    }
}
