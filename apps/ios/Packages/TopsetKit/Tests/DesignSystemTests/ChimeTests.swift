import Testing

@testable import DesignSystem

@Suite("Chime")
struct ChimeTests {
    @Test("each sound belongs to the moment that plays it, with its own haptic")
    func moment() {
        for chime in Chime.allCases {
            #expect(chime.cue.chime == chime)
            #expect(chime.cue.pattern != nil)
        }
    }

    @Test("a preview taps on every Haptics level but Off")
    func previewHaptic() {
        for chime in Chime.allCases {
            #expect(CueSettings(haptics: .full, sounds: false).feels(chime.cue))
            #expect(CueSettings(haptics: .minimal, sounds: false).feels(chime.cue))
            #expect(!CueSettings(haptics: .off, sounds: true).feels(chime.cue))
        }
    }
}
