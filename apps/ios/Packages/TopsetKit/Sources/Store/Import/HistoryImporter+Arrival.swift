import Foundation
import HistoryFiles
import SwiftData
import Training

extension HistoryImporter {
    /// An import that just landed, for History's Undo bar.
    public struct Added: Sendable, Hashable {
        public let batchID: String
        public let workouts: Int
    }

    /// What became of a file handed to Topset.
    public enum Arrival: Sendable, Hashable {
        case added(Added)
        /// Every workout in it was on the phone already.
        case alreadyHere(workouts: Int, from: HistoryFile.Source)
        /// It holds no workouts Topset can read, and why.
        case notWorkouts(HistoryFile.Problem)
        /// Screenshots or photos with no sets to read in them.
        case noSetsInPictures
        /// It couldn't be opened at all.
        case unopened
    }

    /// Brings a file in with nothing to answer: from the share sheet, Files,
    /// or another app's Open in. Names Topset isn't sure of go in as its best
    /// guess and wait under Names to check.
    public func bringIn(from url: URL) async -> Arrival {
        let loaded = await Task.detached(priority: .userInitiated) { () -> Data? in
            // Files hands out access for the length of the read only.
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            // A file gone or unreadable is part of normal use: the lifter is told, nothing is reported.
            return try? Data(contentsOf: url)
        }.value
        guard let loaded else { return .unopened }
        return await bringIn(loaded, fileName: url.lastPathComponent)
    }

    func bringIn(_ data: Data, fileName: String, preferred: WeightUnit = .current) async -> Arrival {
        let taken = snapshot()
        let read = await Task.detached(priority: .userInitiated) {
            Result(catching: { () throws(HistoryFile.Problem) in
                Self.settled(try HistoryFile.read(data), from: data, preferred: preferred, snapshot: taken)
            })
        }.value
        switch read {
        case .failure(let problem):
            Diagnostics.note("import held no workouts", area: "import", ["reason": .name("\(problem)")])
            return .notWorkouts(problem)
        case .success(let file) where file.workouts.isEmpty:
            return .notWorkouts(.empty)
        case .success(let file):
            guard let batch = await importInBackground(file, fileName: fileName) else {
                return .alreadyHere(workouts: file.workouts.count, from: file.source)
            }
            return .added(Added(batchID: batch.id, workouts: batch.workoutCount))
        }
    }
}
