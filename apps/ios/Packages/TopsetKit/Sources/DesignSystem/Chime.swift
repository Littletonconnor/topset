import Foundation

/// Topset's three sounds: rest over, a new best and a finished workout.
/// Each is a few soft sine bells, synthesized here instead of shipped as
/// audio files, so the notes the design system draws are the sound. They
/// play quieter than system sounds and last under a second and a half.
/// Nonisolated, so the app renders them off the main thread.
nonisolated public enum Chime: String, CaseIterable, Sendable {
    /// Two notes rising a fourth: time to lift, not an alarm.
    case restOver = "rest-over"
    /// Three notes climbing with the haptic's three taps, then a shimmer.
    case newBest = "new-best"
    /// A warm major chord that resolves: the work is done.
    case workoutDone = "workout-done"

    /// One bell: when it starts, its pitch, how long it rings and how loud.
    struct Note: Sendable {
        let at: Double
        let hertz: Double
        let length: Double
        let volume: Double
    }

    var notes: [Note] {
        switch self {
        case .restOver:
            [
                Note(at: 0, hertz: 1318.5, length: 0.35, volume: 0.22),
                Note(at: 0.14, hertz: 1760, length: 0.45, volume: 0.22),
            ]
        case .newBest:
            [
                Note(at: 0, hertz: 1046.5, length: 0.3, volume: 0.16),
                Note(at: 0.09, hertz: 1318.5, length: 0.3, volume: 0.17),
                Note(at: 0.18, hertz: 1568, length: 0.35, volume: 0.18),
                Note(at: 0.3, hertz: 2093, length: 0.8, volume: 0.14),
            ]
        case .workoutDone:
            [
                Note(at: 0, hertz: 261.6, length: 1.3, volume: 0.12),
                Note(at: 0.03, hertz: 523.3, length: 1.2, volume: 0.12),
                Note(at: 0.06, hertz: 659.3, length: 1.2, volume: 0.1),
                Note(at: 0.09, hertz: 784, length: 1.25, volume: 0.1),
            ]
        }
    }

    /// "rest-over.wav": the name a notification gives when it plays this sound.
    public var fileName: String { "\(rawValue).wav" }

    static let sampleRate = 44_100
    /// The loudest any sound peaks, well under full scale.
    static let peak = 0.45
    /// A bell's overtones: the octave and the twelfth, quietly.
    private static let partials: [(multiple: Double, level: Double)] = [(1, 1), (2, 0.18), (3, 0.05)]
    private static let attack = 0.012

    /// How long the sound lasts, its last bell's tail included.
    var duration: Double { (notes.map { $0.at + $0.length }.max() ?? 0) + 0.05 }

    /// The sound as samples from -1 to 1, peaking at `peak`.
    func samples() -> [Double] {
        let count = Int(duration * Double(Self.sampleRate))
        var out = [Double](repeating: 0, count: count)
        for note in notes {
            let start = Int(note.at * Double(Self.sampleRate))
            let length = Int(note.length * Double(Self.sampleRate))
            for index in 0..<length where start + index < count {
                let time = Double(index) / Double(Self.sampleRate)
                let envelope =
                    time < Self.attack
                    ? time / Self.attack : pow(1e-4, (time - Self.attack) / (note.length - Self.attack))
                var value = 0.0
                for partial in Self.partials {
                    value += partial.level * sin(2 * .pi * note.hertz * partial.multiple * time)
                }
                out[start + index] += note.volume * envelope * value
            }
        }
        let loudest = out.map(abs).max() ?? 0
        guard loudest > 0 else { return out }
        return out.map { $0 * Self.peak / loudest }
    }

    /// The sound as a 16-bit mono WAV file.
    public func wav() -> Data {
        let pcm = samples().map { Int16(max(-1, min(1, $0)) * Double(Int16.max)) }
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let bytes = UInt32(pcm.count * 2)
        data.append(contentsOf: Array("RIFF".utf8))
        append(UInt32(36) + bytes)
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(1))
        append(UInt32(Self.sampleRate))
        append(UInt32(Self.sampleRate * 2))
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: Array("data".utf8))
        append(bytes)
        for sample in pcm { append(sample) }
        return data
    }
}
