import Contracts
import Foundation
import Testing

@testable import APITypes

/// The generated API types read every payload the schema package says is valid,
/// and every payload a released app version sent, so a Zod change the Swift
/// types cannot decode fails here before it reaches a phone.
@Suite("Generated API types")
struct TypesTests {
    /// Each schema with fixtures and its generated type. A fixture folder with no
    /// entry here fails the coverage test below.
    static let types: [String: any (Decodable & Sendable).Type] = [
        "Athlete": Components.Schemas.Athlete.self,
        "AthleteProfile": Components.Schemas.AthleteProfile.self,
        "ChallengePlay": Components.Schemas.ChallengePlay.self,
        "ConnectionPreferences": Components.Schemas.ConnectionPreferences.self,
        "ConsentDecision": Components.Schemas.ConsentDecision.self,
        "CustomExerciseSpec": Components.Schemas.CustomExerciseSpec.self,
        "FeatureList": Components.Schemas.FeatureList.self,
        "Feedback": Components.Schemas.Feedback.self,
        "FeedbackSpec": Components.Schemas.FeedbackSpec.self,
        "FindPeople": Components.Schemas.FindPeople.self,
        "Gym": Components.Schemas.Gym.self,
        "GymSpec": Components.Schemas.GymSpec.self,
        "HomeLayout": Components.Schemas.HomeLayout.self,
        "HomeLayoutSpec": Components.Schemas.HomeLayoutSpec.self,
        "Insight": Components.Schemas.Insight.self,
        "InsightEventSpec": Components.Schemas.InsightEventSpec.self,
        "Latest": Components.Schemas.Latest.self,
        "LifterGoal": Components.Schemas.LifterGoal.self,
        "MetricBatch": Components.Schemas.MetricBatch.self,
        "ProgramUpload": Components.Schemas.ProgramUpload.self,
        "ProgramVersion": Components.Schemas.ProgramVersion.self,
        "Proposal": Components.Schemas.Proposal.self,
        "ProtectedResourceMetadata": Components.Schemas.ProtectedResourceMetadata.self,
        "ProposalAcceptance": Components.Schemas.ProposalAcceptance.self,
        "Session": Components.Schemas.Session.self,
        "SessionChanges": Components.Schemas.SessionChanges.self,
        "SessionOverride": Components.Schemas.SessionOverride.self,
        "SettingsSpec": Components.Schemas.SettingsSpec.self,
    ]

    struct Fixture: CustomTestStringConvertible, Sendable {
        let schema: String
        let url: URL
        var testDescription: String { "\(schema)/\(url.lastPathComponent)" }
    }

    static let fixtures: URL = URL(filePath: #filePath).resolvingSymlinksInPath()
        .deletingLastPathComponent()  // Generated
        .deletingLastPathComponent()  // APITypesTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // APITypes
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // ios
        .deletingLastPathComponent()  // apps
        .deletingLastPathComponent()  // repository root
        .appending(path: "packages/schema/fixtures")

    /// The JSON files one level down in each schema folder under `folder`. The
    /// tools folder holds MCP tool inputs and outputs, which the app never decodes.
    static func files(in folder: URL) -> [Fixture] {
        let manager = FileManager.default
        let schemas = (try? manager.contentsOfDirectory(atPath: folder.path())) ?? []
        return schemas.filter { $0 != "tools" }.sorted().flatMap { schema in
            let directory = folder.appending(path: schema)
            let names = (try? manager.contentsOfDirectory(atPath: directory.path())) ?? []
            return names.filter { $0.hasSuffix(".json") }.sorted().map {
                Fixture(schema: schema, url: directory.appending(path: $0))
            }
        }
    }

    /// fixtures/valid, then fixtures/released/<app version> for each version.
    static func allFixtures() -> [Fixture] {
        let released = fixtures.appending(path: "released")
        let versions = (try? FileManager.default.contentsOfDirectory(atPath: released.path())) ?? []
        return files(in: fixtures.appending(path: "valid"))
            + versions.sorted().flatMap { files(in: released.appending(path: $0)) }
    }

    @Test("every fixture folder has a generated type here")
    func coversEveryFixture() {
        let missing = Set(Self.allFixtures().map(\.schema)).subtracting(Self.types.keys)
        #expect(missing.isEmpty, "Add these to TypesTests.types: \(missing.sorted())")
    }

    @Test("decodes", arguments: allFixtures())
    func decodes(_ fixture: Fixture) throws {
        let type = try #require(Self.types[fixture.schema])
        let data = try Data(contentsOf: fixture.url)
        _ = try WireFormat.decoder().decode(type, from: data)
    }
}
