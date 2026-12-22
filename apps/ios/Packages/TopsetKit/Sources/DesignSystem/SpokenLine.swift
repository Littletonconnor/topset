import AVFoundation

/// Speaks a short line in the phone's own voice, in English, the language the
/// app is written in.
@MainActor
final class SpokenLine {
    private let synthesizer = AVSpeechSynthesizer()
    private let relay: SpeechRelay

    /// `onEnd` runs when a line has been said, or was cut off.
    init(onEnd: @escaping @MainActor () -> Void) {
        relay = SpeechRelay { Task { @MainActor in onEnd() } }
        synthesizer.delegate = relay
    }

    var isSpeaking: Bool { synthesizer.isSpeaking }

    func say(_ line: String) {
        let utterance = AVSpeechUtterance(string: line)
        let own = AVSpeechSynthesisVoice.currentLanguageCode()
        utterance.voice = AVSpeechSynthesisVoice(language: own.hasPrefix("en") ? own : "en-US")
        synthesizer.speak(utterance)
    }
}

/// Hears from the synthesizer, which may call off the main thread, so it
/// holds no state of the main actor's.
private nonisolated final class SpeechRelay: NSObject, AVSpeechSynthesizerDelegate, Sendable {
    private let onEnd: @Sendable () -> Void

    init(onEnd: @escaping @Sendable () -> Void) {
        self.onEnd = onEnd
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { onEnd() }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { onEnd() }
}
