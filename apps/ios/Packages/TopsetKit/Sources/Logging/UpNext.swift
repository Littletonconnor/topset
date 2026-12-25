/// The set rest leads to, as the rest bar and the big timer say it.
struct UpNext: Equatable {
    /// "Back Squat".
    let lift: String
    /// "Set 2 · 240 × 4 @ 8".
    let set: String
    /// "240 × 4 @ 8", once a Log set 2 button already names the set.
    let figure: String

    /// The lines under the set on the big timer: the lift, unless the timer
    /// already names it, then the plates to load while resting.
    func details(after exercise: String?, plates: String?) -> [String] {
        [lift == exercise ? nil : lift, plates].compactMap(\.self)
    }
}
