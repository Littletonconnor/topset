import MessageUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("A picture in a message")
struct MessageSheetTests {
    @Test("only a sent message counts as sent", arguments: [MessageComposeResult.sent, .cancelled, .failed])
    func end(result: MessageComposeResult) {
        var heard: [Bool] = []
        let end = MessageEnd { heard.append($0) }
        end.messageComposeViewController(MFMessageComposeViewController(), didFinishWith: result)
        #expect(heard == [result == .sent])
    }
}
