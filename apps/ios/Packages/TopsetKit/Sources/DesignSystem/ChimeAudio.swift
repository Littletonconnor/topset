import AVFoundation
import Dispatch

/// Topset's three sounds and the audio session they play in, on a queue of
/// their own: starting audio waits on another process for an answer, which
/// can take seconds just after launch, and the main thread never waits with it.
actor ChimeAudio {
    /// Why a sound plays, which picks the audio category.
    nonisolated enum Use: Sendable {
        /// A moment in a workout: ambient, so the silent switch wins.
        case cue
        /// A tap on a Hear them row: playback mixed with others, so it is heard on silent.
        case preview
        /// A mile time said out loud: the lifter's music dips under it and a podcast waits, on silent too.
        case voice
    }

    /// A queue rather than the shared pool, whose few threads everything else async needs.
    private nonisolated let queue = DispatchSerialQueue(label: "app.topset.sounds", qos: .userInitiated)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var players: [Chime: AVAudioPlayer] = [:]
    private var use: Use?

    /// The sounds with a player ready.
    var ready: Set<Chime> { Set(players.keys) }

    /// Renders each sound and readies its player. Readying one starts the
    /// audio session, so the session is ambient first: in the category iOS
    /// starts with, opening the app would stop the lifter's music.
    func prepare() throws {
        let missing = Chime.allCases.filter { players[$0] == nil }
        guard !missing.isEmpty else { return }
        if use == nil { try AVAudioSession.sharedInstance().setCategory(.ambient) }
        for chime in missing {
            let player = try AVAudioPlayer(data: chime.wav())
            player.prepareToPlay()
            players[chime] = player
        }
    }

    /// Plays a sound once, from its start.
    func play(_ chime: Chime) {
        guard let player = players[chime] else { return }
        player.currentTime = 0
        player.play()
    }

    /// Sets the session up for `next` and starts it.
    func start(_ next: Use) throws {
        guard use != next else { return }
        let session = AVAudioSession.sharedInstance()
        switch next {
        case .cue: try session.setCategory(.ambient)
        case .preview: try session.setCategory(.playback, options: .mixWithOthers)
        case .voice:
            try session.setCategory(
                .playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        }
        try session.setActive(true)
        use = next
    }

    /// Gives the audio back after a spoken line, unless a sound has taken the session since.
    func endVoice() throws {
        guard use == .voice else { return }
        use = nil
        try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
