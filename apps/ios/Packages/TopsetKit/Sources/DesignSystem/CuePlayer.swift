import AVFoundation
import CoreHaptics
import UIKit

/// Plays Topset's own haptic patterns and its three sounds. Sounds use the
/// ambient audio category: they mix over the lifter's music without
/// pausing or lowering it, follow the volume, and the Ring/Silent switch
/// silences them, as Apple's guidelines ask. A phone without Core Haptics
/// gets Apple's success tap instead of a pattern.
@MainActor
public final class CuePlayer {
    public static let shared = CuePlayer()

    private var engine: CHHapticEngine?
    private var players: [Chime: AVAudioPlayer] = [:]
    private var rendering: Task<Void, Never>?
    private var audioReady = false

    /// Where a failure goes: the app points it at crash reporting. The
    /// area is a fixed name such as "cue.haptics"; a cue that fails still
    /// shows on screen.
    public var onFailure: (any Error, String) -> Void = { _, _ in }

    private init() {}

    /// Plays everything the cue has that `settings` allows: its system tap,
    /// its own pattern and its sound. For cues played from code, not a trigger.
    public func play(_ cue: Cue, settings: CueSettings) {
        if settings.feels(cue), cue.pattern == nil { systemTap(cue) }
        playOwn(cue, settings: settings)
    }

    /// The cue's own pattern and sound; `.cue(_:trigger:)` plays its system tap.
    func playOwn(_ cue: Cue, settings: CueSettings) {
        if settings.feels(cue), let pattern = cue.pattern { play(pattern) }
        if let chime = settings.sound(for: cue) { play(chime) }
    }

    /// Plays a sound once, whatever the Sounds switch says: You › Sounds and
    /// haptics' Hear them rows. Sounds are rendered off the main thread when
    /// the app opens; one asked for before that plays once they are ready.
    public func play(_ chime: Chime) {
        prepareAudio()
        guard let player = players[chime] else {
            let waiting = prepare()
            Task {
                await waiting.value
                players[chime]?.play()
            }
            return
        }
        player.currentTime = 0
        player.play()
    }

    /// Renders the three sounds off the main thread and keeps a player for
    /// each, so no tap waits on synthesis. Call when the app opens.
    @discardableResult
    public func prepare() -> Task<Void, Never> {
        if let rendering { return rendering }
        let task = Task {
            let sounds = await Task.detached(priority: .utility) {
                Dictionary(uniqueKeysWithValues: Chime.allCases.map { ($0, $0.wav()) })
            }.value
            for (chime, data) in sounds {
                do {
                    let player = try AVAudioPlayer(data: data)
                    player.prepareToPlay()
                    players[chime] = player
                } catch {
                    onFailure(error, "cue.sound")
                }
            }
        }
        rendering = task
        return task
    }

    /// Writes the rest-over chime where notifications find their sounds
    /// (Library/Sounds), so a rest that ends in a pocket sounds the same.
    /// Cheap after the first time; call off the main thread when the app opens.
    /// Throws when the file cannot be written; the notification then plays
    /// iOS's own sound.
    public nonisolated static func installNotificationSound() throws {
        let manager = FileManager.default
        guard let library = manager.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
        let folder = library.appending(path: "Sounds", directoryHint: .isDirectory)
        let file = folder.appending(path: Chime.restOver.fileName)
        guard !manager.fileExists(atPath: file.path()) else { return }
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        try Chime.restOver.wav().write(to: file, options: .atomic)
    }

    private func prepareAudio() {
        guard !audioReady else { return }
        audioReady = true
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            // The default category still follows the silent switch.
            onFailure(error, "cue.audio-session")
        }
    }

    private func play(_ pattern: CuePattern) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            return
        }
        do {
            let engine = try self.engine ?? CHHapticEngine()
            engine.isAutoShutdownEnabled = true
            self.engine = engine
            try engine.start()
            try engine.makePlayer(with: pattern.pattern()).start(atTime: CHHapticTimeImmediate)
        } catch {
            // The engine can be busy (a call, the camera); the moment still shows on screen.
            self.engine = nil
            onFailure(error, "cue.haptics")
        }
    }

    private func systemTap(_ cue: Cue) {
        switch cue {
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .liftDone, .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .setLogged: UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.7)
        default: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}
