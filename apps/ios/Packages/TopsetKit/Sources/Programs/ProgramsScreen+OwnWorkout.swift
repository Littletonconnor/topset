import DesignSystem
import SwiftUI

/// Workouts on the Train tab that are no day of a program.
extension ProgramsScreen {
    /// A row that starts one.
    func workoutRow(_ title: LocalizedStringKey, symbol: String, route: ProgramsRoute) -> some View {
        Button {
            onRoute(route)
        } label: {
            HStack {
                Label {
                    Text(title).foregroundStyle(Palette.ink)
                } icon: {
                    RowIcon(symbol)
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .contentShape(.rect)
        }
        .listRowBackground(Palette.surface1)
    }
}
