/// The set rest leads to, as the rest bar and the big timer say it.
struct UpNext: Equatable {
    let exerciseID: String
    /// "Back Squat".
    let lift: String
    /// "Set 2 · 240 × 4 @ 8".
    let set: String
    /// "240 × 4 @ 8", once a Log set 2 button already names the set.
    let figure: String
}
