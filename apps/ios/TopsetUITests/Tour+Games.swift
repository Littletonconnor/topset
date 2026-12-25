extension Tour {
    /// Friends for a lifter with the five games running, each game's page, and calling a set.
    static let games = [
        game("games", []), game("games-ball", ["Who gets the ball?"]), game("games-bingo", ["One square from bingo"]),
        game("games-sun", ["Almost down"]), game("games-relay", ["3.4 mi to hand over"]),
        game("games-match", ["Your turn: 20"]), game("games-call", ["Your call", "Call a set"]),
    ]

    private static func game(_ name: String, _ path: [String]) -> Start {
        Start(name: name, screen: "home", seed: "games", taps: false, path: ["Friends"] + path)
    }
}
