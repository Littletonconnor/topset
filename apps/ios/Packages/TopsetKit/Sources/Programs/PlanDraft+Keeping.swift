import Contracts
import Foundation
import Store
import SwiftUI
import Training

/// What of a draft outlives its sheet: see `KeptPlan`.
extension PlanDraft {
    /// The plan has lifts, and they or their days changed since the sheet opened.
    var hasNewWork: Bool {
        plan.days.contains { !$0.prescriptions.isEmpty } && plan.days != opened.days
    }

    /// Edits, a new program with work in it, or one the lifter came back to.
    var isWorthKeeping: Bool {
        original == nil ? isContinued || hasNewWork : !changes.isEmpty
    }

    /// Keeps the draft as it stands, or drops what was kept once there is nothing to keep.
    func keep(as id: String, in defaults: UserDefaults = .standard) {
        guard isWorthKeeping else { return KeptPlan.forget(id, in: defaults) }
        var plan = plan
        // Train lists a new program by its name.
        if original == nil { plan.name = displayName }
        KeptPlan(id: id, plan: plan, original: original, fromWeek: fromWeek).keep(in: defaults)
    }

    /// Puts back the edits kept for `id`. Ones made to a plan that has changed
    /// since are dropped, so saving them can't undo what came after.
    func takeBack(_ id: String, currentWeek: Int = 1, in defaults: UserDefaults = .standard) {
        guard let kept = KeptPlan.kept(id, in: defaults) else { return }
        guard kept.original == original else { return KeptPlan.forget(id, in: defaults) }
        plan = kept.plan
        fromWeek = max(kept.fromWeek, currentWeek)
        Diagnostics.note("unsaved edits put back", area: "programs", ["changes": .int(changes.count)])
    }
}

/// Keeps a draft on this phone a second after each change, and at once when the app is left.
struct KeepsPlan: ViewModifier {
    let draft: PlanDraft
    let id: String
    /// False once it is saved or thrown away, so the closing sheet can't bring it back.
    let isOn: Bool
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .task(id: Mark(plan: draft.plan, fromWeek: draft.fromWeek, isOn: isOn)) {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled { keep() }
            }
            .onChange(of: phase) { if phase != .active { keep() } }
    }

    private struct Mark: Equatable {
        let plan: ProgramSpec
        let fromWeek: Int
        let isOn: Bool
    }

    private func keep() {
        if isOn { draft.keep(as: id) }
    }
}
