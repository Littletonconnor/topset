extension Tour {
    /// A friend's program opened from its link, and the week with friends once it runs.
    static let together = [
        Start(name: "friends-program", screen: "shared-program", taps: false),
        Start(name: "friends-program-dead", screen: "shared-program-dead", taps: false),
        Start(name: "together-train", screen: "programs", seed: "together", taps: false),
        Start(name: "together-program", screen: "programs-program", seed: "together", taps: false),
        Start(name: "together-pins", screen: "programs-together", seed: "together", taps: false),
        Start(name: "together-day", screen: "programs-together", seed: "together", taps: false, path: ["Maya, Bench"]),
        Start(name: "together-friends", screen: "home", seed: "together", taps: false, path: ["Friends"]),
    ]
}
