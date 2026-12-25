/// A lift that works the same muscle and leaves a sore joint alone, with what
/// makes it easier there. The lists are what coaches reach for, best first.
/// Nothing is guessed: a muscle with no lift for a joint rests instead.
public struct EasierLift: Hashable, Sendable {
    public let id: String
    /// "Palms facing in, elbows close. Easier on your shoulder."
    public let cue: String

    init(_ id: String, _ cue: String) {
        self.id = id
        self.cue = cue
    }

    /// The first lift on the list that the lifter can do here.
    /// - Parameter fits: whether the gym has it and it isn't one that hurts too.
    public static func lift(for spot: SoreSpot, mainMuscle: String?, fits: (String) -> Bool) -> EasierLift? {
        guard let muscle = mainMuscle.flatMap(Muscle.init(rawValue:)) else { return nil }
        return lifts(for: spot, muscle).first { fits($0.id) }
    }

    /// Every lift to reach for, best first.
    public static func lifts(for spot: SoreSpot, _ muscle: Muscle) -> [EasierLift] {
        switch spot {
        case .shoulder: shoulder(muscle)
        case .elbow: elbow(muscle)
        case .wrist: wrist(muscle)
        case .lowerBack: lowerBack(muscle)
        case .hip: hip(muscle)
        case .knee: knee(muscle)
        case .ankle: ankle(muscle)
        case .neck: neck(muscle)
        case .muscle: []
        }
    }
}

// MARK: Arms and shoulders

extension EasierLift {
    private static func shoulder(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .chest:
            [
                .init("neutral-grip-dumbbell-bench-press", "Palms facing in, elbows close. Easier on your shoulder."),
                .init("neutral-grip-machine-chest-press", "Palms facing in, on a fixed path. Easier on your shoulder."),
                .init("dumbbell-floor-press", "The floor stops your elbows before your shoulder stretches."),
                .init("machine-chest-press", "A fixed path, so your shoulder has less to hold steady."),
            ]
        case .upperChest:
            [
                .init("landmine-chest-press", "You press up and forward, not back over your shoulder."),
                .init("neutral-grip-incline-dumbbell-press", "Palms facing in, elbows close. Easier on your shoulder."),
                .init("low-incline-dumbbell-press", "A lower bench asks less of your shoulder."),
            ]
        case .frontDelts:
            [
                .init("landmine-press", "You press up and forward, never straight overhead."),
                .init("neutral-grip-dumbbell-shoulder-press", "Palms facing in give your shoulder more room."),
                .init("neutral-grip-machine-shoulder-press", "Palms facing in give your shoulder more room."),
            ]
        case .sideDelts:
            [
                .init("dumbbell-scaption", "Arms a little in front of you. Stop at shoulder height."),
                .init("cable-lateral-raise", "Go light and stop just under shoulder height."),
            ]
        case .rearDelts:
            [
                .init("chest-supported-reverse-fly", "The bench holds you still, so you can go light and slow."),
                .init("reverse-pec-deck", "A fixed path, so your shoulder has less to hold steady."),
            ]
        default: shoulderElsewhere(muscle)
        }
    }

    private static func shoulderElsewhere(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .triceps:
            [
                .init("triceps-rope-pushdown", "Your elbows stay by your sides, so your shoulder rests."),
                .init("triceps-bar-pushdown", "Your elbows stay by your sides, so your shoulder rests."),
            ]
        case .biceps:
            [
                .init("cable-curl", "Your elbows stay by your sides, so your shoulder rests."),
                .init("dumbbell-curl", "Your elbows stay by your sides, so your shoulder rests."),
            ]
        case .lats:
            [
                .init("neutral-grip-lat-pulldown", "Palms facing in, elbows in front of you. Easier on your shoulder."),
                .init("single-arm-cable-row", "You pull from in front, never from overhead."),
                .init("single-arm-dumbbell-row", "You pull from below, never from overhead."),
            ]
        case .upperBack:
            [
                .init("neutral-grip-seated-cable-row", "Palms facing in, elbows close. Easier on your shoulder."),
                .init("chest-supported-dumbbell-row", "The bench holds you, and your elbows stay close."),
            ]
        case .quads:
            [
                .init("safety-squat-bar-squat", "You hold handles in front, not a bar behind you."),
                .init("leg-press", "Nothing on your shoulders and nothing to hold up."),
                .init("leg-extension", "Nothing on your shoulders and nothing to hold up."),
            ]
        case .glutes: [.init("barbell-hip-thrust", "The bar sits on your hips, so your shoulder rests.")]
        case .hamstrings: [.init("lying-leg-curl", "Nothing to hold, so your shoulder rests.")]
        default: []
        }
    }

    private static func elbow(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .chest:
            [
                .init("pec-deck", "Your elbow stays at one angle, so it never has to press."),
                .init("cable-fly", "Your elbow stays at one angle, so it never has to press."),
                .init("dumbbell-fly", "Your elbow stays at one angle, so it never has to press."),
            ]
        case .upperChest:
            [
                .init("low-to-high-cable-fly", "Your elbow stays at one angle, so it never has to press."),
                .init("incline-dumbbell-fly", "Your elbow stays at one angle, so it never has to press."),
            ]
        case .frontDelts:
            [
                .init("cable-front-raise", "Your arm stays long, so your elbow never has to press."),
                .init("dumbbell-front-raise", "Your arm stays long, so your elbow never has to press."),
            ]
        case .triceps:
            [
                .init("triceps-rope-pushdown", "Your hands turn freely, and it's light when your elbow is most bent."),
                .init("single-arm-cable-pushdown", "One arm at a time, so your elbow finds its own path."),
            ]
        case .biceps:
            [
                .init("cable-hammer-curl", "Thumbs up takes the strain off the inside of your elbow."),
                .init("seated-hammer-curl", "Thumbs up takes the strain off the inside of your elbow."),
            ]
        case .lats:
            [
                .init("straight-arm-pulldown", "Works your lats without bending your elbow."),
                .init("cable-pullover", "Works your lats without bending your elbow."),
                .init("neutral-grip-lat-pulldown", "Palms facing in is easier on your elbow."),
            ]
        case .upperBack:
            [
                .init("neutral-grip-seated-cable-row", "Palms facing in is easier on your elbow."),
                .init("chest-supported-dumbbell-row", "Palms facing in is easier on your elbow."),
            ]
        default: []
        }
    }

    private static func wrist(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .chest:
            [
                .init("neutral-grip-dumbbell-bench-press", "Palms facing in keep your wrists straight."),
                .init("pec-deck", "Your forearms do the pushing, so your wrists rest."),
                .init("cable-fly", "Nothing bends your wrists back."),
            ]
        case .upperChest:
            [
                .init("neutral-grip-incline-dumbbell-press", "Palms facing in keep your wrists straight."),
                .init("low-to-high-cable-fly", "Nothing bends your wrists back."),
            ]
        case .frontDelts:
            [
                .init("neutral-grip-dumbbell-shoulder-press", "Palms facing in keep your wrists straight."),
                .init("neutral-grip-machine-shoulder-press", "Palms facing in keep your wrists straight."),
            ]
        case .triceps: [.init("triceps-rope-pushdown", "The rope lets your wrists stay straight.")]
        case .biceps:
            [
                .init("cable-hammer-curl", "Thumbs up keeps your wrists straight."),
                .init("seated-hammer-curl", "Thumbs up keeps your wrists straight."),
            ]
        case .lats: [.init("neutral-grip-lat-pulldown", "Palms facing in keep your wrists straight.")]
        case .upperBack: [.init("neutral-grip-seated-cable-row", "Palms facing in keep your wrists straight.")]
        case .quads: [.init("leg-press", "Nothing to hold, so your wrists rest.")]
        default: []
        }
    }

    private static func neck(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .sideDelts: [.init("cable-lateral-raise", "Keep your shoulders down, away from your ears.")]
        case .rearDelts: [.init("chest-supported-reverse-fly", "The bench holds you, so your neck stays long.")]
        default: []
        }
    }
}
