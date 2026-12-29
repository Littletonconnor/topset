import DesignSystem
import Onboarding
import Settings
import Store
import SwiftData
import SwiftUI

/// Between the lifter and the tabs: the page about the free week, or about
/// carrying on, when payment is on for them and nothing is paid for. It never
/// comes up over a workout or a run, and the tabs open whenever Topset isn't sure.
struct MembershipGate<Tabs: View>: View {
    let athlete: Athlete
    let version: String
    let sync: SyncService
    let membership: MembershipService
    let signIn: any SignInService
    /// Something is under way that must not be interrupted, besides a workout.
    let isBusy: () -> Bool
    let onLeave: (SettingsRoute) -> Void
    @ViewBuilder let tabs: () -> Tabs

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var isShown = false
    @State private var signingIn = false

    var body: some View {
        Group {
            if isShown {
                SubscribeScreen(
                    athlete: athlete, version: version, sync: sync, membership: membership, onRoute: open
                )
                .pageWidth()
                .motionTransition(.fade)
            } else {
                tabs()
            }
        }
        .motion(.enter, value: isShown)
        .sheet(isPresented: $signingIn) {
            SignInSheet(signIn: signIn, reason: .init(for: athlete)) { signingIn = false }
        }
        .environment(membership)
        // Launch and coming back, the switch turning on, and the session arriving each ask again.
        .task(id: [scenePhase == .active, membership.isAsked, sync.configuration != nil]) {
            guard scenePhase == .active else { return }
            await membership.refresh()
        }
        .task { await membership.follow() }
        .onChange(of: membership.isOffered, initial: true) { _, offered in show(offered) }
        // A workout under way put it off: it comes the next time Topset is opened.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { show(membership.isOffered) }
        }
    }

    private func show(_ offered: Bool) {
        isShown = offered && !isBusy() && WorkoutLog(context: context).activeWorkout() == nil
    }

    private func open(_ route: SettingsRoute) {
        if route == .signIn {
            signingIn = true
        } else {
            onLeave(route)
        }
    }
}
