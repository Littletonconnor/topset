import CoreHaptics
import UIKit

/// Plays Topset's own haptic patterns and its three sounds. Sounds in a
/// workout use the ambient audio category: they mix over the lifter's music
/// without pausing or lowering it, follow the volume, and the Ring/Silent
/// switch silences them, as Apple's guidelines ask. A sound the lifter taps
/// to hear in You › Sounds and haptics plays even on silent, still mixed
/// over their music, the way iOS's own Sounds settings play a tone. A phone
/// without Core Haptics gets Apple's success tap instead of a pattern.
@MainActor
public final class CuePlayer {
    public static let shared = CuePlayer()

    private let haptics = CueHaptics()
    private let audio = ChimeAudio()
    private var linesSaid = 0
    private lazy var voice = SpokenLine { [weak self] in self?.releaseAudio() }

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
        if let chime = settings.sound(for: cue) { play(chime, as: .cue) }
    }

    /// You › Sounds and haptics' Hear them rows: the moment's own haptic, as
    /// the Haptics level allows, and its sound whatever the Sounds switch and
    /// the Ring/Silent switch say, since the lifter asked to hear it.
    public func preview(_ chime: Chime, settings: CueSettings) {
        let cue = chime.cue
        if settings.feels(cue), let pattern = cue.pattern { play(pattern) }
        play(chime, as: .preview)
    }

    /// Says a short line out loud, such as a mile's time, with the phone
    /// locked too. The lifter's music comes back up once it's said.
    public func say(_ line: String) {
        linesSaid += 1
        Task {
            await start(.voice)
            voice.say(line)
        }
    }

    /// Gives the audio back. iOS refuses that in the same moment the voice
    /// ends, so it waits for half a second, and leaves it to a line asked for since.
    private func releaseAudio() {
        let said = linesSaid
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard said == linesSaid, !voice.isSpeaking else { return }
            do {
                try await audio.endVoice()
            } catch {
                onFailure(error, "cue.audio-release")
            }
        }
    }

    /// Plays a sound once. Sounds are readied when the app opens; one asked
    /// for before that plays once they are ready.
    private func play(_ chime: Chime, as use: ChimeAudio.Use) {
        Task {
            await start(use)
            await load()
            await audio.play(chime)
        }
    }

    private func start(_ use: ChimeAudio.Use) async {
        do {
            try await audio.start(use)
        } catch {
            // The sound still tries to play in whatever category the session has.
            onFailure(error, "cue.audio-session")
        }
    }

    /// Readies the three sounds off the main thread, so no tap waits on
    /// synthesis or on starting audio. Call when the app opens.
    public func prepare() {
        Task(priority: .utility) { await load() }
    }

    private func load() async {
        do {
            try await audio.prepare()
        } catch {
            onFailure(error, "cue.sound")
        }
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

    private func play(_ pattern: CuePattern) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            return
        }
        Task {
            do {
                try await haptics.play(pattern)
            } catch {
                // The engine can be busy (a call, the camera); the moment still shows on screen.
                onFailure(error, "cue.haptics")
            }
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

/// Core Haptics' engine, which stops by itself when nothing plays.
nonisolated struct PhoneEngine: CueHaptics.Engine {
    private let engine: CHHapticEngine

    init() throws {
        engine = try CHHapticEngine()
        engine.isAutoShutdownEnabled = true
    }

    func start() throws { try engine.start() }

    func play(_ pattern: CHHapticPattern) throws {
        try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
    }
}
