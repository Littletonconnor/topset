import DesignSystem
import Foundation
import Health
import Logging
import Store
import SwiftData
import SwiftUI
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
    private let signIn: any SignInService

    /// - Parameter bundle: where the version shown in Settings comes from.
    public init(bundle: Bundle = .main) {
        CrashReporting.start()
        // UI tests launch with -TopsetFresh to start from an empty phone.
        ScreenTour.eraseIfAsked()
        PerfProbe.start()
        do {
            container = try TopsetStore.makeContainer()
        } catch {
            // Without its database the app can do nothing useful, and a crash
            // report with the cause beats a blank screen.
            fatalError("Could not open the Topset database: \(error)")
        }
        version = bundle.versionDescription
        // Sync has no configuration until the lifter signs in; until then the
        // outbox keeps every change for later.
        let sync = SyncService(container: container)
        _sync = State(initialValue: sync)
        signIn = Self.makeSignIn(sync: sync)
        _health = State(initialValue: HealthService(container: container))
        // The notification center holds its delegate weakly; this scene keeps it alive.
        let router = NotificationRouter()
        UNUserNotificationCenter.current().delegate = router
        _notifications = State(initialValue: router)
        // The Live Activity's buttons run in this process, even in the background.
        WorkoutActivity.install(container: container)
        Catalog.warm()
        Self.drawNewCatalogExercises()
        Self.styleNavigationBars()
        #if DEBUG
            // `pnpm ios:run --seed week3` launches with -TopsetSeed week3.
            if let seed = UserDefaults.standard.string(forKey: DemoSeed.key) {
                DemoSeed.apply(seed, to: container.mainContext)
            }
            // Screenshots launch with -TopsetScreen to open one screen.
            ScreenTour.prepare(container.mainContext)
        #endif
        Self.registerCustomExercises(in: container)
    }

    /// Supabase Auth, picking up the session kept from the last launch. Only
    /// if the production addresses were unreadable does the stand-in run.
    private static func makeSignIn(sync: SyncService) -> any SignInService {
        guard let backend = Backend.production else { return OnDeviceSignIn() }
        let signIn = SupabaseSignIn(backend: backend, sync: sync)
        Task { await signIn.restore() }
        return signIn
    }

    /// Large titles in the heavy weight the rest of Topset's titles use,
    /// still scaled with Dynamic Type. SwiftUI has no modifier for it.
    private static func styleNavigationBars() {
        let metrics = UIFontMetrics(forTextStyle: .largeTitle)
        let large = UIFont.systemFont(ofSize: 34, weight: .heavy)
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: metrics.scaledFont(for: large)]
    }

    /// Catalog exercises the design system has no drawing for yet get their
    /// icon family's drawing ("squat" draws a back squat) rather than the
    /// blank fallback. Read off the main thread, then registered on it; an
    /// exercise with its own drawing keeps it.
    private static func drawNewCatalogExercises() {
        Task.detached(priority: .utility) {
            let drawings = Catalog.all.map { (id: $0.id, drawing: ExerciseMovement.drawing(forIcon: $0.icon)) }
            await MainActor.run {
                for exercise in drawings { ExerciseIcon.register(drawing: exercise.drawing, for: exercise.id) }
            }
        }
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
            RootView(version: version, sync: sync, health: health, signIn: signIn)
                // Screens that wait on the server, such as Connect your AI, ask sync to look sooner.
                .environment(sync)
                .environment(notifications)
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
