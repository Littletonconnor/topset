import Contracts
import Testing

@testable import Friends

@Suite("Find people's words")
struct FindPeopleTextTests {
    private let people = ["Ana", "Sam H.", "Sam R.", "Samira D.", "Zoë É."].map {
        FindPeopleRecord.Person(athleteID: $0, name: $0)
    }

    @Test(
        "a search finds first names and last initials, and a whole last name by its initial",
        arguments: [
            ("sam", ["Sam H.", "Sam R.", "Samira D."]), ("Sam Rodriguez", ["Sam R."]), ("sam r", ["Sam R."]),
            ("zoe", ["Zoë É."]), (" ANA ", ["Ana"]), ("ana diaz", []), ("jordan", []), ("  ", []),
        ] as [(String, [String])])
    func finds(_ query: String, _ names: [String]) {
        #expect(FindPeopleText.matches(people, query).map(\.name) == names)
    }

    @Test("the count, and what fills the list")
    func words() {
        #expect(FindPeopleText.lifters(nil) == "Find people")
        #expect(FindPeopleText.lifters(1) == "1 lifter")
        #expect(FindPeopleText.lifters(1214) == "1,214 lifters")
        #expect(FindPeopleText.toCome(FindPeopleRecord(lifters: 3, people: [])) == nil)
        #expect(
            FindPeopleText.toCome(FindPeopleRecord(lifters: 3, people: [], toCome: 1))
                == "1 more shows here once Topset has told them.")
        #expect(FindPeopleText.nobody(" Jordan ") == "No Jordan yet")
    }
}
