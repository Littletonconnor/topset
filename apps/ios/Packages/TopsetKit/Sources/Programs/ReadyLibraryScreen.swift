import DesignSystem
import Store
import SwiftUI
import Training

/// See other programs: every ready-made program, each fitted to the lifter when it opens.
struct ReadyLibraryScreen: View {
    let shownID: String
    let onPick: (ReadyPrograms.Program) -> Void

    var body: some View {
        List {
            Section {
                ForEach(ReadyProgram.all) { program in
                    SceneChoice(
                        program.name, detail: Self.detail(program), exerciseID: Self.lift(program),
                        isSelected: program.id == shownID
                    ) { onPick(program) }
                }
                .sceneChoiceRow()
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Programs")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The lift the program is known for: the one its answer is drawn with.
    static func lift(_ program: ReadyPrograms.Program) -> String {
        let want = ReadyPrograms.Want.allCases.first { ReadyProgram.asked($0)?.id == program.id }
        return want?.drawing ?? "leg-press"
    }

    /// "2 to 5 days a week", or "2 days a week" for a program with one version.
    static func detail(_ program: ReadyPrograms.Program) -> String {
        let days = program.versions.map(\.days.count)
        guard let low = days.min(), let high = days.max(), low < high else {
            return String(localized: "\(days.first ?? 0) days a week")
        }
        return String(localized: "\(low) to \(high) days a week")
    }
}
