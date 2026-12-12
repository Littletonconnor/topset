import DesignSystem
import Store
import SwiftUI

/// An earlier program's own timeline, from the change log.
struct ProgramHistoryScreen: View {
    let program: Program
    let entries: [ChangeEntry]

    var body: some View {
        ScrollView {
            TimelineCard(program: program, rows: ProgramTimeline(program: program, entries: entries).rows) { _ in }
                .padding(.horizontal, Space.s5)
                .padding(.vertical, Space.s4)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: program.name))
        .navigationBarTitleDisplayMode(.inline)
    }
}
