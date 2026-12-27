import DesignSystem
import Testing
import Training

@testable import Programs

@Suite("How long have you been lifting?")
struct ExperienceScreenTests {
    @MainActor
    @Test("each answer says something different, over a lift of its own")
    func answers() {
        #expect(Set(Experience.allCases.map(ExperienceScreen.detail)).count == Experience.allCases.count)
        #expect(Set(Experience.allCases.map(ExperienceScreen.drawing)).count == Experience.allCases.count)
    }
}
