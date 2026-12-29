/// What the sky over one run, ride or class says: one big number, and a flag for
/// each mile that was timed.
nonisolated struct CardioSky: Hashable, Sendable {
    nonisolated struct Mile: Hashable, Sendable, Identifiable {
        /// The mile's place.
        let id: String
        /// How tall its flag is, from 0 to 1.
        let share: Double
        /// "9:05" and "/mi", which take the big number's place while the flag is touched.
        let number: String
        let unit: String
        /// "Mile 5".
        let name: String
        /// On the flag, "9:05"; nil where there is no room.
        var top: String?
        /// Under it, "5".
        var label: String?
    }

    let title: String
    let number: String
    let unit: String
    /// "53:00 · Sunday, Dec 20".
    let note: String
    /// The first to the last; empty for a class with only its time.
    let miles: [Mile]
    let fastest: Mile.ID?
    /// "A flag for each mile. Taller is faster."
    let caption: String
}
