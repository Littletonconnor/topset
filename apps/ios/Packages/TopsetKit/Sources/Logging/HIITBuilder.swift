import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A new HIIT workout: type each move and tap its picture, spin its weight and time, then Start. It is an ordinary
/// workout from there on, done in rounds.
public struct HIITBuilder: View {
    private let onStart: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var plan = HIITPlan()
    @State private var path: [MovePick] = []
    /// Done typing: the workout as a list, with Start.
    @State private var isListing = false
    @State private var asksToClose = false

    /// - Parameter onStart: the workout is running, and opens once this has closed.
    public init(onStart: @escaping () -> Void) {
        self.onStart = onStart
    }

    public var body: some View {
        NavigationStack(path: $path) {
            Group {
                if isListing {
                    HIITPlanList(plan: $plan, onEdit: { path.append(MovePick($0, isEdit: true)) }, onStart: start)
                } else {
                    MovePicker(added: plan.moves.map(\.name)) { path.append($0) }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { closeButton }
                ToolbarItem(placement: .primaryAction) { nextButton }
            }
            .navigationDestination(for: MovePick.self) { pick in
                MoveWheelsScreen(pick) { move in
                    plan.put(move)
                    path.removeLast()
                }
            }
        }
        .interactiveDismissDisabled(!plan.moves.isEmpty)
        // The last move deleted: back to typing one.
        .onChange(of: plan.moves.isEmpty) { _, isEmpty in if isEmpty { isListing = false } }
    }

    private var closeButton: some View {
        Button(role: .close) {
            if plan.moves.isEmpty { dismiss() } else { asksToClose = true }
        }
        .confirmationDialog("Delete this workout?", isPresented: $asksToClose, titleVisibility: .visible) {
            Button("Delete workout", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
    }

    @ViewBuilder private var nextButton: some View {
        if isListing {
            Button("Add a move", systemImage: "plus") { isListing = false }
        } else if !plan.moves.isEmpty {
            Button("Done") { isListing = true }
        }
    }

    private func start() {
        guard WorkoutLog(context: context).start(plan) != nil else { return }
        onStart()
    }
}
