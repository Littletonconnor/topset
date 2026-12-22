import AVFoundation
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

    private var engine: CHHapticEngine?
    private var players: [Chime: AVAudioPlayer] = [:]
    private var rendering: Task<Void, Never>?
    private var audioUse: AudioUse?
    private lazy var voice = SpokenLine { [weak self] in self?.releaseAudio() }

    /// Why a sound plays, which picks the audio category.
    private enum AudioUse {
        /// A moment in a workout: ambient, so the silent switch wins.
        case cue
        /// A tap on a Hear them row: playback mixed with others, so it is heard on silent.
        case preview
        /// A mile time said out loud: the lifter's music dips under it and a podcast waits, on silent too.
        case voice
    }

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
        setAudio(for: .voice)
        voice.say(line)
    }

    /// Gives the audio back. iOS refuses that in the same moment the voice ends, so it waits for half a second.
    private func releaseAudio() {
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard audioUse == .voice, !voice.isSpeaking else { return }
            audioUse = nil
            do {
                try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            } catch {
                onFailure(error, "cue.audio-release")
            }
        }
    }

    /// Plays a sound once. Sounds are rendered off the main thread when the
    /// app opens; one asked for before that plays once they are ready.
    private func play(_ chime: Chime, as use: AudioUse) {
        setAudio(for: use)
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

    private func setAudio(for use: AudioUse) {
        guard audioUse != use else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            switch use {
            case .cue: try session.setCategory(.ambient)
            case .preview: try session.setCategory(.playback, options: .mixWithOthers)
            case .voice:
                try session.setCategory(
                    .playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
            }
            try session.setActive(true)
            audioUse = use
        } catch {
            // The sound still tries to play in whatever category the session has.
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
