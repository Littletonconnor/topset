import Contracts
import Foundation

/// The demo lifter's monthly groups.
extension DemoFriends {
    /// Invited to one group, in another with two finished months.
    var clubs: ClubsRecord? {
        read([
            "clubs": [
                club("invited", "Sunday long run", state: "invited", [Self.jo, Self.theo, Self.sam])
                    .merging(["invited_by": Self.jo.name, "maker": Self.jo.name, "months": []]) { $1 },
                club("joined", "Dawn milers", state: "joined", [Self.sam, Self.maya, Self.riley, Self.alexandra])
                    .merging([
                        "maker": Self.sam.name, "can_rename": true, "can_delete": true,
                        "months": [
                            pastMonth(-1, goal: 100, ran: 108.4, mine: 31.2),
                            pastMonth(-2, goal: 110, ran: 92.7, mine: 24.5),
                        ],
                    ]) { $1 },
            ]
        ])
    }

    private func club(_ id: String, _ name: String, state: String, _ people: [Person]) -> JSON {
        let members = people.enumerated().map { index, person in
            clubMember(person, miles: 30.8 - Double(index) * 7.5, joined: joins(person, club: state, last: index == 3))
        }
        return [
            "id": "clb_\(id)", "name": name, "state": state, "can_edit_goal": state == "joined", "month": month(0),
            "goal_m": miles(120), "metres": miles(69.9), "members": members,
            "goal_choices": [
                "usual_m": miles(96), "easy_m": miles(90), "challenging_m": miles(120), "stretch_m": miles(140),
            ],
        ]
    }

    /// Everyone is in but the lifter of a group they are only invited to, and the last person asked.
    private func joins(_ person: Person, club state: String, last: Bool) -> Bool {
        !(last || (person.isMe && state == "invited"))
    }

    private func clubMember(_ person: Person, miles count: Double, joined: Bool) -> JSON {
        var json = member(person, state: joined ? "joined" : "invited", ["friend": !person.isMe, "metres": 0])
        guard joined else {
            json["invited_by"] = Self.sam.name
            json["invited_on"] = ago(2)
            return json
        }
        json["metres"] = miles(count)
        json["usual_m"] = miles(count + 3)
        json["runs"] = [
            ["local_date": ago(5), "metres": miles(count - 4), "seconds": 3300 as Double],
            ["local_date": ago(1), "metres": miles(4), "seconds": 2280 as Double],
        ]
        return json
    }

    private func pastMonth(_ offset: Int, goal: Double, ran: Double, mine: Double) -> JSON {
        [
            "month": month(offset), "goal_m": miles(goal), "metres": miles(ran), "mine_m": miles(mine),
            "reached": ran >= goal,
        ]
    }
}
