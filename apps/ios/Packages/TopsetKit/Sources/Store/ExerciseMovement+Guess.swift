extension ExerciseMovement {
    /// Key words in exercise names, checked in this order: "leg curl" before "curl".
    private static let keywords: [(word: String, movement: ExerciseMovement)] = [
        ("leg curl", .legCurl), ("hamstring curl", .legCurl), ("leg extension", .legExtension),
        ("calf", .calfRaise), ("shrug", .shrug), ("thrust", .hipThrust), ("bridge", .hipThrust),
        ("lunge", .lunge), ("split squat", .lunge), ("step up", .lunge), ("squat", .squat), ("leg press", .squat),
        ("deadlift", .hinge), ("rdl", .hinge), ("good morning", .hinge), ("swing", .hinge),
        ("incline", .inclinePress), ("overhead", .overheadPress), ("shoulder press", .overheadPress),
        ("military", .overheadPress), ("bench", .flatPress), ("chest press", .flatPress), ("dip", .flatPress),
        ("push up", .flatPress), ("fly", .fly), ("flye", .fly), ("pec deck", .fly), ("pulldown", .pulldown),
        ("pull up", .pulldown), ("chin up", .pulldown), ("row", .row), ("face pull", .row), ("curl", .curl),
        ("pushdown", .tricepsExtension), ("tricep", .tricepsExtension), ("skull", .tricepsExtension),
        ("extension", .tricepsExtension), ("raise", .raise), ("press", .flatPress),
    ]

    /// The movement an exercise name most likely means; `core` when nothing fits.
    static func guess(from name: String) -> ExerciseMovement {
        keywords.first { name.contains($0.word) }?.movement ?? .core
    }
}
