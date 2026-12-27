/// What the sky over one run, ride or class says: one big number, a bar for
/// each mile, and a line on the ground.
nonisolated struct CardioSky: Hashable, Sendable {
    nonisolated struct Bar: Hashable, Sendable, Identifiable {
        /// The mile's place.
        let id: String
        /// 0 to 1; 0 has nothing in it.
        let share: Double
        /// "9:05" and "/mi", which take the big number's place while the bar is touched.
        let number: String
        let unit: String
        /// "Mile 5".
        let name: String
        /// Over the bar, "9:05"; nil where there is no room.
        var top: String?
        /// Under it, "5".
        var label: String?

        var isEmpty: Bool { share <= 0 }
    }

    let title: String
    let number: String
    let unit: String
    /// "53:00 · Sun, Dec 20".
    let note: String
    /// The first to the last; empty for a class with only its time.
    let bars: [Bar]
    /// The fastest mile.
    let marked: Bar.ID?
    /// "Mile 5", then " was your fastest" more quietly.
    let ground: String
    let groundMore: String
}
