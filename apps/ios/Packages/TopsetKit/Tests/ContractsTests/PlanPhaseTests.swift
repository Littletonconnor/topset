import Foundation
import Testing

@testable import Contracts

@Suite("Program phases")
struct PlanPhaseTests {
    private struct Input: Decodable {
        let program: ProgramSpec
    }

    private func threePhases() throws -> ProgramSpec {
        let data = try ProgramPlanTests.schemaFixture("tools/propose_program.input/three-phases.json")
        return try WireFormat.decoder().decode(Input.self, from: data).program
    }

    @Test("decodes the schema's draft of three phases, and writes it back the same")
    func roundTrips() throws {
        let spec = try threePhases()
        #expect(spec.phases.count == 3)
        #expect(spec.phases.first?.name == spec.phaseName)
        let again = try WireFormat.decoder().decode(ProgramSpec.self, from: WireFormat.encoder().encode(spec))
        #expect(again == spec)
    }

    @Test("a phase on its own is a program with no phases, which writes neither key")
    func onItsOwn() throws {
        let spec = try threePhases()
        let last = try #require(spec.phases.last)
        let program = spec.program(of: last)
        #expect(program.name == spec.name)
        #expect(program.weeks == last.weeks)
        #expect(program.phases.isEmpty)
        let json = try #require(
            JSONSerialization.jsonObject(with: WireFormat.encoder().encode(program)) as? [String: Any])
        #expect(json["phase_name"] == nil)
        #expect(json["later_phases"] == nil)
    }

    @Test("decodes a later phase's place in its upload, and writes null for a program with one")
    func uploads() throws {
        let data = try ProgramPlanTests.schemaFixture("ProgramUpload/later-phase.json")
        var upload = try WireFormat.decoder().decode(ProgramUpload.self, from: data)
        #expect((upload.phase?.number ?? 0) > 1)
        let again = try WireFormat.decoder().decode(ProgramUpload.self, from: WireFormat.encoder().encode(upload))
        #expect(again == upload)
        upload.phase = nil
        let json = try #require(
            JSONSerialization.jsonObject(with: WireFormat.encoder().encode(upload)) as? [String: Any])
        #expect(json["phase"] is NSNull)
    }
}
