import Foundation
import Testing

@testable import Activities

@Suite("Shared import")
struct SharedImportTests {
    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(
            path: "shared-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    @Test("an export's header row passes; a note, a link or nothing does not")
    func looksLikeExport() {
        #expect(SharedImport.looksLikeExport(Data("Date,Exercise Name,Weight,Reps\n2026-01-01,Bench,135,5".utf8)))
        #expect(SharedImport.looksLikeExport(Data("Date\tExercise\tReps\n".utf8)))
        #expect(SharedImport.looksLikeExport(Data([0x50, 0x4B, 0x03, 0x04, 0x14, 0x00])))
        #expect(!SharedImport.looksLikeExport(Data("Remember to stretch".utf8)))
        #expect(!SharedImport.looksLikeExport(Data("https://example.com".utf8)))
        #expect(!SharedImport.looksLikeExport(Data()))
    }

    @Test("a saved export is taken once, out of the shared folder")
    func saveThenTake() throws {
        let shared = folder()
        let data = Data("Date,Exercise,Reps\n".utf8)
        try SharedImport.save(data, named: "strong.csv", in: shared)
        let taken = try #require(try SharedImport.take(from: shared))
        #expect(taken.lastPathComponent == "strong.csv")
        #expect(try Data(contentsOf: taken) == data)
        #expect(try SharedImport.take(from: shared) == nil)
    }

    @Test("a second share replaces the first one still waiting")
    func latestWins() throws {
        let shared = folder()
        try SharedImport.save(Data("a,b\n".utf8), named: "old.csv", in: shared)
        try SharedImport.save(Data("c,d\n".utf8), named: "new.csv", in: shared)
        #expect(try SharedImport.take(from: shared)?.lastPathComponent == "new.csv")
    }

    @Test("a file the card found no workouts in is dropped")
    func cleared() throws {
        let shared = folder()
        try SharedImport.save(Data("a,b\n".utf8), named: "old.csv", in: shared)
        SharedImport.clear(shared)
        #expect(try SharedImport.take(from: shared) == nil)
    }

    @Test("names are a file's last part, and text without a name is a CSV")
    func fileName() {
        #expect(SharedImport.fileName("workouts.csv") == "workouts.csv")
        #expect(SharedImport.fileName("../../etc/x.csv") == "x.csv")
        #expect(SharedImport.fileName("WorkoutExport") == "WorkoutExport.csv")
        #expect(SharedImport.fileName(nil) == "Shared export.csv")
        #expect(SharedImport.fileName("..") == "Shared export.csv")
    }
}
