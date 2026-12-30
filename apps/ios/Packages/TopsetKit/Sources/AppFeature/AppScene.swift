import DesignSystem
import Foundation
import Health
import Logging
import Store
import SwiftData
import SwiftUI
import Training
import UIKit
import UserNotifications

/// The app's one window: opens the on-device database, starts sync and shows
/// the root view. Kept here rather than in the app target so the entry point
/// stays one line and everything it does is built and tested with the package.
public struct AppScene: Scene {
    private let container: ModelContainer
    private let version: String
    @State private var sync: SyncService
    @State private var health: HealthService
    @State private var notifications: NotificationRouter
    @State private var runs: RunKeeper
    @State private var watch: WatchLink
    @State private var membership: MembershipService
    private let signIn: any SignInService

    /// - Parameter bundle: where the version shown in Settings comes from.
    public init(bundle: Bundle = .main) {
        PerfProbe.start()
        CrashReporting.start()
        // Each step's time goes to Sentry with the launch, so a hang report names the slow one.
        var watch = Stopwatch()
        // UI tests launch with -TopsetFresh to start from an empty phone.
        ScreenTour.eraseIfAsked()
        do {
            container = try TopsetStore.makeContainer()
        } catch {
            // Without its database the app can do nothing useful, and a crash
            // report with the cause beats a blank screen.
            fatalError("Could not open the Topset database: \(error)")
        }
        let databaseMs = watch.lap()
        version = bundle.versionDescription
        // Sync has no configuration until the lifter signs in; until then the
        // outbox keeps every change for later.
        let sync = SyncService(container: container)
        _sync = State(initialValue: sync)
        (signIn, _membership) = (Self.makeSignIn(sync: sync), State(initialValue: MembershipService(sync: sync)))
        let syncMs = watch.lap()
        let health = HealthService(container: container)
        _health = State(initialValue: health)
        // A run another app saves to Health arrives with Topset closed, and goes out to friends at once.
        health.watchRuns { await BackgroundSync.send(sync) }
        let healthMs = watch.lap()
        // The notification center holds its delegate weakly; this scene keeps it alive.
        let router = NotificationRouter()
        UNUserNotificationCenter.current().delegate = router
        _notifications = State(initialValue: router)
        // The Live Activity's button, Siri, Shortcuts and the controls run in this process, even in
        // the background, where no screen has set the lifter's unit, effort scale and rest.
        let lifter = Profile(context: container.mainContext).current()
        WeightUnitSetting.shared.unit = lifter?.preferences?.units ?? .pounds
        EffortScaleSetting.shared.scale = EffortScale(lifter?.experience)
        RestSettingStore.shared.setting = lifter?.preferences?.rest ?? RestSetting()
        WorkoutActivity.install(container: container)
        QuickStart.install(container: container, router: router)
        // A message from the Watch starts Topset with no screen, so the link opens here.
        let watchLink = WatchLink.opened(
            WatchLink(container: container, sync: sync, health: health, router: router))
        _watch = State(initialValue: watchLink)
        router.finishWorkout = { [weak watchLink] in await watchLink?.finishLeftRunning($0) }
        // A run the app closed on goes on tracking, also when iOS relaunches Topset with no screen.
        let runs = RunKeeper(container: container)
        _runs = State(initialValue: runs)
        runs.reopen()
        let activityMs = watch.lap()
        Catalog.warm()
        ReadyProgram.warm()
        LiftGuide.warm()
        ExerciseIcon.warm()
        let catalogMs = watch.lap()
        Self.prepareSounds()
        let soundsMs = watch.lap()
        #if DEBUG
            // `pnpm ios:run --seed week3` launches with -TopsetSeed week3.
            if let seed = UserDefaults.standard.string(forKey: DemoSeed.key) {
                DemoSeed.apply(seed, to: container.mainContext)
                // A demo program's rests are part of the demo.
                UserDefaults.standard.set(true, forKey: ProgramBook.followsRestKey)
            }
            // Screenshots launch with -TopsetScreen to open one screen.
            ScreenTour.prepare(container.mainContext)
        #endif
        Self.registerCustomExercises(in: container)
        if let lifter { Profile(context: container.mainContext).keepOneGym(of: lifter) }
        Diagnostics.note(
            "launch steps timed", area: "launch",
            [
                "database_ms": .double(databaseMs), "sync_ms": .double(syncMs), "health_ms": .double(healthMs),
                "activity_ms": .double(activityMs), "catalog_ms": .double(catalogMs), "sounds_ms": .double(soundsMs),
                "custom_exercises_ms": .double(watch.lap()), "total_ms": .double(watch.total),
            ])
        LaunchWait.current.appBuilt()
    }

    /// The three sounds render off the main thread, and rest notifications
    /// play the app's own chime from Library/Sounds; both off the launch path.
    private static func prepareSounds() {
        CuePlayer.shared.onFailure = { error, area in Diagnostics.report(error, area: area) }
        CuePlayer.shared.prepare()
        Task.detached(priority: .utility) {
            do {
                try CuePlayer.installNotificationSound()
            } catch {
                Diagnostics.report(error, area: "cue.notification-sound")
            }
        }
    }

    /// Supabase Auth, picking up the session kept from the last launch. Only
    /// if the production addresses were unreadable does the stand-in run.
    private static func makeSignIn(sync: SyncService) -> any SignInService {
        #if DEBUG
            // `scripts/xcode.sh month` signs in to a server on the same Mac.
            if let backend = TestServer.backend {
                let signIn = SupabaseSignIn(backend: backend, sync: sync, vault: TestVault())
                Task { await signIn.restore(thenEvery: .seconds(60)) }
                return signIn
            }
        #endif
        guard let backend = Backend.production else { return OnDeviceSignIn() }
        let signIn = SupabaseSignIn(backend: backend, sync: sync)
        Task { await signIn.restore(thenEvery: .seconds(60)) }
        return signIn
    }

    /// Makes the lifter's own exercises findable and drawn everywhere.
    private static func registerCustomExercises(in container: ModelContainer) {
        ExerciseBook(context: container.mainContext).registerAll()
        for exercise in Catalog.customExercises {
            ExerciseIcon.register(drawing: ExerciseMovement.drawing(forIcon: exercise.icon), for: exercise.id)
        }
    }

    public var body: some Scene {
        WindowGroup {
            RootView(
                version: version, sync: sync, health: health, runs: runs, membership: membership, signIn: signIn
            )
            // Screens that wait on the server, such as Connect your AI, ask sync to look sooner.
            .environment(sync)
            .environment(notifications)
            .environment(watch)
            .task { await RetiredFiles.remove() }
        }
        .modelContainer(container)
    }
}

extension Bundle {
    /// "0.1 (1)": the marketing version and the build number.
    var versionDescription: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}
