import Testing
import UniformTypeIdentifiers

@testable import Onboarding

@MainActor
@Suite("Import file picker")
struct ImportFileTests {
    /// Compared as types, not by file name: tests run without the iOS service
    /// that knows which type a file extension stands for.
    @Test("CSV, TSV, text and Excel exports match a type of their own, not only the catch-all")
    func textExports() {
        for type in [UTType.commaSeparatedText, .tabSeparatedText, .plainText, .spreadsheet] {
            #expect(ImportFile.pickable.contains(type), "\(type.identifier)")
        }
    }

    @Test("a file with no extension or an unknown type can still be chosen")
    func anyFile() {
        #expect(ImportFile.pickable.contains(.data))
    }
}
