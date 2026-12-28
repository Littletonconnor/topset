import Foundation

/// People the demo lifter could add through a friend, and one who asked them.
extension DemoFriends {
    static let dana = Person(id: "ath_dana", name: "Dana Ruiz")
    static let luis = Person(id: "ath_luis", name: "Luis Ortega")
    static let kim = Person(id: "ath_kim", name: "Kim Adler")

    /// Riley's friends: two to ask, two the lifter has too, and the lifter.
    var rileysFriends: [JSON] {
        [
            listed(Self.dana, "stranger", mutual: ["Jo Park", "Maya Okafor"]), listed(Self.luis, "asked"),
            listed(Self.jo, "friend"), listed(Self.maya, "friend"), listed(Self.sam, "me"),
        ]
    }

    /// Kim found the lifter through Maya and Theo.
    var kimAsks: JSON {
        [
            "athlete_id": Self.kim.id, "display_name": Self.kim.name, "asked_at": today.ISO8601Format(),
            "mutual": [Self.maya.name, Self.theo.name],
        ]
    }

    private func listed(_ person: Person, _ standing: String, mutual: [String] = []) -> JSON {
        ["athlete_id": person.id, "display_name": person.name, "standing": standing, "mutual": mutual]
    }
}
