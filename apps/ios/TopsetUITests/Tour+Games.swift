extension Tour {
    /// Friends for a lifter with the games and the challenges on one thing running, each game's page, and calling a set.
    static let games = [
        game("games", []), game("games-ball", ["Who gets the ball?"]), game("games-bingo", ["One square from bingo"]),
        game("games-sun", ["Almost down"]), game("games-relay", ["3.4 mi to hand over"]),
        game("games-match", ["Your turn: 20"]), game("games-call", ["Your call", "Call a set"]),
        game("races-how", ["Add", "New challenge", "First to 100 push-ups"]),
        game("games-push-ups", ["36 to go"]), game("games-add", ["36 to go", "Add push-ups"]),
        game("games-most-reps", ["You’re 3 reps ahead"]), game("games-deck", ["14:20 to beat"]),
        game("games-card", ["14:20 to beat", "Turn the first card"]), game("games-hang", ["14 sec to catch Maya"]),
        game("games-hanging", ["14 sec to catch Maya", "Hang now"]), game("games-mile", ["16 sec to catch Maya"]),
        game("games-first-miles", ["9.4 mi to go"]),
    ]

    private static func game(_ name: String, _ path: [String]) -> Start {
        Start(name: name, screen: "home", seed: "games", taps: false, path: ["Friends"] + path)
    }
}
