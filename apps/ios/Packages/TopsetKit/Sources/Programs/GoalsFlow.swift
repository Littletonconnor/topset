import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The running program's goals as a sheet, from Today's Goal card.
public struct GoalsFlow: View {
    private let onClose: () -> Void
    @Query(ProgramQuery.all()) private var programs: [Program]

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let program = programs.first(where: { $0.status == .active }) { GoalsScreen(program: program) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: onClose)
                }
            }
        }
    }
}
