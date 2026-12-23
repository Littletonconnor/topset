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
                    ChoiceRow(program.name, detail: program.summary, isSelected: program.id == shownID) {
                        onPick(program)
                    }
                    .listRowBackground(Palette.surface1)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Programs")
        .navigationBarTitleDisplayMode(.inline)
    }
}
