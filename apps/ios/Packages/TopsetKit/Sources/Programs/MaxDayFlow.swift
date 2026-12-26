import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A day to test the squat, bench or deadlift: pick it and the lifts, see the
/// weeks that lead there, and start. While they run it opens on how far along they are.
public struct MaxDayFlow: View {
    let onClose: () -> Void

    @Environment(\.modelContext) private var context
    /// Read once as it opens, so starting or stopping never changes the page under the tap.
    @State private var run: MaxDayRun?
    @State private var isRead = false
    @State private var picks: [MaxDayPick] = []
    @State private var day = MaxDayPick.usualDate()
    @State private var chosen: Set<MaxDay.Lift> = []
    @State private var showsWeeks = false

    public init(onClose: @escaping () -> Void) { self.onClose = onClose }

    public var body: some View {
        NavigationStack {
            Group {
                if let run {
                    MaxDayWeeksScreen(run: run, isRunning: true, onMove: { move(run) }, onStop: { stop(run) })
                } else if isRead {
                    MaxDaySetupScreen(day: $day, chosen: $chosen, picks: picks) { showsWeeks = true }
                        .navigationDestination(isPresented: $showsWeeks) {
                            let plan = MaxDayRun(day: day, startedOn: .now, lifts: lifts)
                            MaxDayWeeksScreen(run: plan, isRunning: false, onStart: start)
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
            run = MaxDayRun.current()
            isRead = true
        }
        .task {
            guard picks.isEmpty else { return }
            picks = await MaxDayPick.all(in: context.container)
            chosen = Set(picks.filter { $0.maxLb != nil }.map(\.kind))
            if ScreenTour.current == "max-day-weeks" { showsWeeks = !chosen.isEmpty }
        }
    }

    /// The chosen lifts, in the order they are tested.
    private var lifts: [MaxDayRun.Lift] { picks.filter { chosen.contains($0.kind) }.compactMap(\.lift) }

    private func start() {
        ProgramBook(context: context).startMaxDay(on: day, lifts: lifts)
        onClose()
    }

    private func move(_ run: MaxDayRun) {
        ProgramBook(context: context).moveMaxDay(run)
        self.run = MaxDayRun.current()
    }

    private func stop(_ run: MaxDayRun) {
        ProgramBook(context: context).stopMaxDay(run)
        onClose()
    }
}
