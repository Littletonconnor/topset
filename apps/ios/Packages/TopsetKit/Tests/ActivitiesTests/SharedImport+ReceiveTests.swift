import Foundation
import Testing
import UniformTypeIdentifiers

@testable import Activities

@MainActor
@Suite("Shared import from the share sheet")
struct SharedImportReceiveTests {
    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(
            path: "receive-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    private func provider(_ text: String, _ type: UTType, name: String? = nil) -> NSItemProvider {
        let provider = NSItemProvider(item: Data(text.utf8) as NSData, typeIdentifier: type.identifier)
        provider.suggestedName = name
        return provider
    }

    @Test("a CSV export is saved under its name")
    func savesCSV() async throws {
        let shared = folder()
        let outcome = await SharedImport.receive(
            [provider("Date,Exercise Name,Reps\n", .commaSeparatedText, name: "strong.csv")], in: shared)
        #expect(outcome == .saved)
        #expect(SharedImport.take(from: shared)?.lastPathComponent == "strong.csv")
    }

    @Test("CSV shared as plain text is saved too")
    func savesText() async {
        let shared = folder()
        let outcome = await SharedImport.receive([provider("Date,Exercise,Reps\n", .plainText)], in: shared)
        #expect(outcome == .saved)
        #expect(SharedImport.take(from: shared) != nil)
    }

    @Test("a shared note is refused and nothing is saved")
    func refusesNote() async {
        let shared = folder()
        let outcome = await SharedImport.receive([provider("Leg day was great", .plainText)], in: shared)
        #expect(outcome == .notExport)
        #expect(SharedImport.take(from: shared) == nil)
    }
}
