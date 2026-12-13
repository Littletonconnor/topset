import Foundation
import Testing

@testable import Contracts

@Suite("Connection preferences record")
struct ConnectionPreferencesRecordTests {
    @Test("auto-accept travels as the contract's words")
    func words() throws {
        let off = ConnectionPreferencesRecord(autoAcceptSessionTweaks: false, saveReports: true, sharesHealth: true)
        let json = String(decoding: try WireFormat.encoder().encode(off), as: UTF8.self)
        #expect(json == #"{"auto_accept":"off","posts_to_home":true,"save_reports":true,"shares_health":true}"#)
        let read = try WireFormat.decoder().decode(ConnectionPreferencesRecord.self, from: Data(json.utf8))
        #expect(read == off)
    }

    @Test("a server that sends no Home switch leaves posting on")
    func homeDefault() throws {
        let json = #"{"auto_accept":"off","save_reports":true,"shares_health":true}"#
        let read = try WireFormat.decoder().decode(ConnectionPreferencesRecord.self, from: Data(json.utf8))
        #expect(read.postsToHome)
    }
}
