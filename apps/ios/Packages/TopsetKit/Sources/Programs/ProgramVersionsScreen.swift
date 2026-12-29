import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A program's versions, from its own page. A version opens what it changed.
struct ProgramVersionsScreen: View {
    let program: Program

    @Query(ProgramQuery.changes()) private var changes: [ChangeEntry]
    @State private var toast: ToastMessage?

    var body: some View {
        ProgramHistoryScreen(program: program, entries: changes)
            .navigationDestination(for: ChangeLogStep.self) { step in
                if case .version(_, let number) = step {
                    VersionScreen(program: program, number: number) { toast = $0 }
                }
            }
            .toast($toast)
    }
}
