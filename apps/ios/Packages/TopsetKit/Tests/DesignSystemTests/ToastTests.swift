import Testing

@testable import DesignSystem

@MainActor
@Suite("Toast")
struct ToastTests {
    @Test("one line stays 6 seconds, a why line 8")
    func seconds() {
        #expect(ToastMessage.undo("Finding cleared") {}.seconds == 6)
        #expect(ToastMessage.topset("Working sets now 185 lb", because: "Last warm-up had 3 left.") {}.seconds == 8)
    }

    @Test("the verb is Undo, or Redo right after an undo")
    func verb() {
        #expect(ToastMessage.undo("Saved as version 4") {}.actionTitle == "Undo")
        #expect(ToastMessage.topset("Working sets now 185 lb", because: nil) {}.actionTitle == "Undo")
        #expect(ToastMessage.redo("Undone. Saved as version 5.") {}.actionTitle == "Redo")
    }

    @Test("VoiceOver hears the change, why, and the verb")
    func announcement() {
        let message = ToastMessage.topset("Working sets now 185 lb", because: "Last warm-up had 3 left.") {}
        #expect(message.announcement == "Working sets now 185 lb. Last warm-up had 3 left. Undo available.")
    }

    @Test("its action runs the change back")
    func action() {
        var undone = false
        ToastMessage.undo("Finding cleared") { undone = true }.action()
        #expect(undone)
    }
}
