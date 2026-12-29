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
    /// The first answer is in, or took too long. Until then a lifter who just signed in sees neither page.
    @State private var isSettled = false

    var body: some View {
        Group {
            if isShown {
                SubscribeScreen(
                    athlete: athlete, version: version, sync: sync, membership: membership, onRoute: open
                )
                .pageWidth()
                .motionTransition(.fade)
            } else if !isSettled && membership.isUndecided && !isUnderWay {
                Palette.bg.ignoresSafeArea().task {
                    // Longer than this and Today opens; the page comes when the answer does.
                    try? await Task.sleep(for: .seconds(3))
                    isSettled = true
                }
            } else {
                tabs().onAppear { isSettled = true }
            }
        }
        .motion(.enter, value: isShown)
        .motion(.enter, value: isSettled)
        .sheet(isPresented: $signingIn) {
            SignInSheet(signIn: signIn, reason: .init(for: athlete)) { signingIn = false }
        }
        .environment(membership)
        // Launch and coming back, the switch turning on, and the session arriving each ask again.
        .task(id: [scenePhase == .active, membership.isAsked, sync.configuration != nil]) {
            guard scenePhase == .active else { return }
            if !athlete.hasAccount { await signIn.readSwitches() }
            await membership.refresh()
            guard !Task.isCancelled else { return }
            show(membership.isOffered)
            isSettled = true
        }
        .task { await membership.follow() }
        .onChange(of: membership.isOffered, initial: true) { _, offered in show(offered) }
        // A workout under way put it off: it comes the next time Topset is opened.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { show(membership.isOffered) }
        }
    }

    private func show(_ offered: Bool) {
        isShown = offered && !isUnderWay
    }

    private var isUnderWay: Bool { isBusy() || WorkoutLog(context: context).activeWorkout() != nil }

    private func open(_ route: SettingsRoute) {
        if route == .signIn {
            signingIn = true
        } else {
            onLeave(route)
        }
    }
}
