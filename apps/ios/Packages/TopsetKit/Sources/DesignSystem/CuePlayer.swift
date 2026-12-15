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
    private var audioReady = false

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

    /// Plays a sound once, whatever the Sounds switch says: You › Sounds and haptics' Hear them rows.
    public func play(_ chime: Chime) {
        prepareAudio()
        let player = players[chime] ?? (try? AVAudioPlayer(data: chime.wav()))
        players[chime] = player
        player?.currentTime = 0
        player?.play()
    }

    /// Writes the rest-over chime where notifications find their sounds
    /// (Library/Sounds), so a rest that ends in a pocket sounds the same.
    /// Cheap after the first time; call when the app opens.
    public nonisolated static func installNotificationSound() {
        let manager = FileManager.default
        guard let library = manager.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
        let folder = library.appending(path: "Sounds", directoryHint: .isDirectory)
        let file = folder.appending(path: Chime.restOver.fileName)
        guard !manager.fileExists(atPath: file.path()) else { return }
        // A missing sound only means the notification plays iOS's own.
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        try? Chime.restOver.wav().write(to: file, options: .atomic)
    }

    private func prepareAudio() {
        guard !audioReady else { return }
        audioReady = true
        // Failing leaves the default category, which the switch still silences.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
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
