import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Bring up a muscle: pick one or two, see what goes up and what holds, and
/// start. While it runs, and once its six weeks are over, it opens on how the
/// muscle is doing instead.
public struct BringUpFlow: View {
    let onClose: () -> Void

    @Environment(\.modelContext) private var context
    @Query private var programs: [Program]
    /// Read once as it opens, so starting or ending one never changes the page under the tap.
    @State private var run: BringUpRun?
    @State private var isRead = false
    @State private var picksAnother = false
    /// Each lift's best set today, for the end to compare with.
    @State private var starts: [String: GoalSet] = [:]

    public init(programID: String, onClose: @escaping () -> Void) {
        self.onClose = onClose
        _programs = Query(filter: #Predicate<Program> { $0.id == programID })
    }

    public var body: some View {
        NavigationStack {
            Group {
                if isRead, let program = programs.first, let plan = program.current?.plan {
                    if let run {
                        BringUpProgressScreen(
                            run: run, plan: plan, onEven: { end(run, in: program) },
                            onAnother: { picksAnother = true }
                        )
                        .navigationDestination(isPresented: $picksAnother) {
                            BringUpPickScreen(now: plan, even: run.even(plan)) { start($0, in: program) }
                        }
                    } else {
                        BringUpPickScreen(now: plan, even: plan) { start($0, in: program) }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose() }
                }
            }
        }
        .onAppear {
            guard !isRead else { return }
            run = programs.first.flatMap { BringUpRun.current(for: $0) }
            isRead = true
        }
        .task {
            guard let plan = programs.first?.current?.plan else { return }
            starts = await BringUpResult.starts(plan, in: context.container)
        }
    }

    private func start(_ trade: BringUpTrade, in program: Program) {
        let run = BringUpRun(trade, programID: program.id, starts: starts)
        ProgramBook(context: context).start(run, in: program)
        onClose()
    }

    private func end(_ run: BringUpRun, in program: Program) {
        ProgramBook(context: context).backToEven(run, in: program)
        onClose()
    }
}
