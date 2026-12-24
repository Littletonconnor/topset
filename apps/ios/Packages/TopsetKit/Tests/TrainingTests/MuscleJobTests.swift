import Testing

@testable import Training

@Suite("The jobs lifts do")
struct MuscleJobTests {
    struct Job: Decodable, Sendable, CustomTestStringConvertible {
        let id: String
        let movementPattern: String
        let primaryMuscles: [String]
        let jobs: [MuscleJob]

        var testDescription: String { id }
        var exercise: MuscleJob.Exercise {
            .init(id: id, movementPattern: movementPattern, primaryMuscles: primaryMuscles)
        }
    }

    struct Gap: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let ids: [String]
        let expected: [MuscleJob]

        var testDescription: String { name }
    }

    struct File: Decodable, Sendable {
        let jobs: [Job]
        let gaps: [Gap]
    }

    static let file = try? loadFixture("muscle-jobs", as: File.self).get()

    @Test("the fixture file loads")
    func fixtureLoads() throws {
        #expect(try loadFixture("muscle-jobs", as: File.self).get().jobs.count > 10)
    }

    @Test("jobs match muscle-jobs.json", arguments: file?.jobs ?? [])
    func jobs(_ job: Job) {
        #expect(MuscleJob.done(by: job.exercise) == Set(job.jobs))
    }

    @Test("gaps match muscle-jobs.json", arguments: file?.gaps ?? [])
    func gaps(_ gap: Gap) throws {
        let jobs = try #require(Self.file?.jobs)
        #expect(MuscleJob.gaps(jobs.filter { gap.ids.contains($0.id) }.map(\.exercise)) == gap.expected)
    }
}
