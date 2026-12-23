import AVFoundation
import Testing

@testable import DesignSystem

@Suite("Chime audio")
struct ChimeAudioTests {
    @Test("readying the sounds leaves the lifter's music playing")
    func readyInAmbient() async throws {
        let audio = ChimeAudio()
        try await audio.prepare()
        #expect(await audio.ready == Set(Chime.allCases))
        #expect(AVAudioSession.sharedInstance().category == .ambient)
    }
}
