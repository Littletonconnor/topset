import Training

/// What a guide topic shows under its words. Drawn from the app's own parts
/// with practice numbers, so it looks like the screen it's about.
enum GuidePicture {
    /// One card of rows: lifts, people, a menu's choices.
    case rows([GuideRow])
    /// The set you're on, with its check.
    case setCard
    /// The rating keys, in RPE or in reps left.
    case rating(repsLeft: Bool)
    case restBar
    /// The row of lifts across the top of a workout.
    case liftStrip([String])
    case lockScreen
    /// What to say to Siri.
    case spoken([GuideTopic.Words])
    /// A week with some days trained.
    case week
    case run

    /// A weight that exists on the lifter's own plates: 135 or 60.
    static func load(lb pounds: Double, kg kilograms: Double) -> String {
        loadText(WeightUnit.current == .kilograms ? WeightUnit.kilograms.toPounds(kilograms) : pounds)
    }
}

/// One row of a picture.
struct GuideRow {
    enum Lead {
        case none
        /// "Mon".
        case day(GuideTopic.Words)
        /// A set's number, or "W1".
        case set(String)
        case step(Int)
        case symbol(String)
        case lift(String)
        case person(String)
        /// A place on a race's board.
        case place(Int, String)
        /// A connected AI, by its stored client name.
        case client(String)
    }

    enum Trail {
        case none
        case check
        case toDo
        case value(String)
        case button(GuideTopic.Words)
        case toggle(Bool)
    }

    var lead: Lead = .none
    let title: GuideTopic.Words
    var detail: GuideTopic.Words?
    var trail: Trail = .none
}
