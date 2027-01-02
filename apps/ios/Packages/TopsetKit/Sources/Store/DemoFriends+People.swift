import Contracts

/// Find people as sync would have stored it: two Sams told apart by a friend, one already asked, and a friend.
extension DemoFriends {
    var people: FindPeopleRecord {
        let strangers = [
            "Aaron B.", "Aisha K.", "Ben T.", "Carla M.", "Dev P.", "Elena R.", "Grace L.", "Noor A.", "Owen S.",
        ].enumerated().map { FindPeopleRecord.Person(athleteID: "ath_demo_people_\($0.offset)", name: $0.element) }
        return FindPeopleRecord(
            lifters: 214,
            people: strangers + [
                .init(athleteID: "ath_demo_people_riley", name: "Riley", standing: .friend),
                .init(athleteID: "ath_demo_people_sam", name: "Sam R.", also: ["Maya"]),
                .init(athleteID: "ath_demo_people_sam2", name: "Sam R."),
                .init(athleteID: "ath_demo_people_tess", name: "Tess W.", standing: .asked),
            ], toCome: 3)
    }
}
