import Foundation
import Testing

@testable import Contracts

@Suite("Settings record")
struct SettingsRecordTests {
    static let json = """
        {"id":"stg_01JBX0B2C3D4E5F6G7H8J9K0MS","rest_compound_s":150,"rest_accessory_s":90,"rest_autostart":true,\
        "rpe_prompt":"working","default_progression":{"kind":"double","miss_limit":2,"miss_action":"hold"},\
        "steps_lb":{"barbell":5,"dumbbell":5,"machine":5,"cable":5},"suggest_warmups":true,\
        "keep_awake":true,"appearance":"dark","haptics":"full","notify":{"rest_done":true,"ai_drafts":true,\
        "reminder":false,"reminder_time":null,"still_running":true,"new_bests":true,"weekly_summary":false},\
        "live_activity":true}
        """

    @Test("reads the rule's kind and writes it back alone, with every null kept")
    func roundTrip() throws {
        let record = try WireFormat.decoder().decode(SettingsRecord.self, from: Data(Self.json.utf8))
        #expect(record.progressionKind == "double")
        #expect(record.notify.reminderTime == nil)
        let written = String(decoding: try WireFormat.encoder().encode(record), as: UTF8.self)
        #expect(written.contains(#""default_progression":{"kind":"double"}"#))
        #expect(written.contains(#""reminder_time":null"#))
    }
}

extension SettingsRecordTests {
    @Test("a server from before sounds sends none: they stay on, and the phone sends them back")
    func soundsDefaultOn() throws {
        var record = try WireFormat.decoder().decode(SettingsRecord.self, from: Data(Self.json.utf8))
        #expect(record.sounds)
        record.sounds = false
        let written = String(decoding: try WireFormat.encoder().encode(record), as: UTF8.self)
        #expect(written.contains(#""sounds":false"#))
    }
}

extension SettingsRecordTests {
    @Test("a server from before challenge results sends none: they stay on, and the phone sends them back")
    func challengeResultsDefaultOn() throws {
        let record = try WireFormat.decoder().decode(SettingsRecord.self, from: Data(Self.json.utf8))
        #expect(record.notify.challengeResults)
        let written = String(decoding: try WireFormat.encoder().encode(record), as: UTF8.self)
        #expect(written.contains(#""challenge_results":true"#))
    }
}
