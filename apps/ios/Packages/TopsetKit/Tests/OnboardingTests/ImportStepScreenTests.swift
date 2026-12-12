import Testing
import UniformTypeIdentifiers

@testable import Onboarding

@MainActor
@Suite("Import step file picker")
struct ImportStepScreenTests {
    @Test("an export with any extension, or none, can be chosen in Files")
    func pickable() {
        let types = ImportStepScreen.pickable
        let exports = ["strong.csv", "workouts.CSV", "WorkoutExport.txt", "export.tsv", "export"]
        for name in exports {
            let type = UTType(filenameExtension: (name as NSString).pathExtension) ?? .data
            #expect(types.contains { type.conforms(to: $0) }, "\(name)")
        }
    }
}
