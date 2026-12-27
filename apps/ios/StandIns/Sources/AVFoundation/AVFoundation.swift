@_exported import Foundation
@_exported import FoundationGaps

public final class AVAudioPlayer: NSObject {
    public var currentTime: TimeInterval = 0
    public var volume: Float = 1
    public init(data: Data) throws {}
    public init(contentsOf url: URL) throws {}
    @discardableResult public func prepareToPlay() -> Bool { true }
    @discardableResult public func play() -> Bool { true }
    public func stop() {}
    public var duration: TimeInterval { 0 }
}
public final class AVAudioSession: NSObject, @unchecked Sendable {
    public enum Category: Sendable { case ambient, playback, playAndRecord, soloAmbient }
    public enum Mode: Sendable { case `default`, voicePrompt, spokenAudio }
    public struct CategoryOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let mixWithOthers = Self(rawValue: 1), duckOthers = Self(rawValue: 2)
        public static let interruptSpokenAudioAndMixWithOthers = Self(rawValue: 17)
    }
    public struct SetActiveOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let notifyOthersOnDeactivation = Self(rawValue: 1)
    }
    static let only = AVAudioSession()
    public class func sharedInstance() -> AVAudioSession { only }
    public private(set) var category = Category.soloAmbient
    public func setCategory(_ category: Category) throws { self.category = category }
    public func setCategory(_ category: Category, options: CategoryOptions) throws { self.category = category }
    public func setCategory(_ category: Category, mode: Mode, options: CategoryOptions = []) throws {
        self.category = category
    }
    public func setActive(_ active: Bool, options: SetActiveOptions = []) throws {}
}
public final class AVSpeechUtterance: NSObject {
    public var voice: AVSpeechSynthesisVoice?
    public init(string: String) {}
}
public final class AVSpeechSynthesisVoice: NSObject {
    public init?(language: String?) {}
    public class func currentLanguageCode() -> String { "en-US" }
}
public protocol AVSpeechSynthesizerDelegate: NSObjectProtocol {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance)
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance)
}
extension AVSpeechSynthesizerDelegate {
    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {}
    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {}
}
public final class AVSpeechSynthesizer: NSObject {
    public weak var delegate: (any AVSpeechSynthesizerDelegate)?
    public var isSpeaking: Bool { false }
    public func speak(_ utterance: AVSpeechUtterance) {}
}
