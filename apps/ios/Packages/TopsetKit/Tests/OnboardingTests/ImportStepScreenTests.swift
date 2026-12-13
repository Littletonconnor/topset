import Testing
import UniformTypeIdentifiers

@testable import Onboarding

@MainActor
@Suite("Import step file picker")
struct ImportStepScreenTests {
    @Test("CSV, TSV, text and Excel exports match a type of their own, not only the catch-all")
    func textExports() {
        let text = ImportStepScreen.pickable.filter { $0 != .data }
        for name in [
            "strong.csv", "workouts.CSV", "WorkoutExport.txt", "export.tsv", "MacroFactor-20261212140431.xlsx",
        ] {
            let type = UTType(filenameExtension: (name as NSString).pathExtension)
            #expect(type.map { found in text.contains { found.conforms(to: $0) } } == true, "\(name)")
        }
    }

    @Test("a file with no extension or an unknown type can still be chosen")
    func anyFile() {
        #expect(ImportStepScreen.pickable.contains(.data))
    }
}
