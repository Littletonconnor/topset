// The lower back and everything under it.

extension EasierLift {
    static func lowerBack(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .quads:
            [
                .init("belt-squat", "The weight hangs from your hips, not your back."),
                .init("leg-press", "The pad holds your back. Stop before your hips curl off it."),
                .init("leg-extension", "You sit against a pad, so your back rests."),
                .init("goblet-squat", "Held in front, a lighter weight keeps you upright."),
            ]
        case .glutes:
            [
                .init("barbell-hip-thrust", "Works your glutes while your back stays still."),
                .init("machine-hip-thrust", "Works your glutes while your back stays still."),
                .init("dumbbell-glute-bridge", "Works your glutes while your back stays still."),
            ]
        case .hamstrings:
            [
                .init("seated-leg-curl", "Works your hamstrings with nothing pulling on your back."),
                .init("lying-leg-curl", "Works your hamstrings with nothing pulling on your back."),
            ]
        case .upperBack:
            [
                .init("chest-supported-dumbbell-row", "The bench holds you up, so your back doesn't have to."),
                .init("chest-supported-t-bar-row", "The pad holds you up, so your back doesn't have to."),
                .init("machine-row", "The pad holds you up, so your back doesn't have to."),
            ]
        case .lats:
            [
                .init("neutral-grip-lat-pulldown", "You sit tall, with no bending over."),
                .init("lat-pulldown", "You sit tall, with no bending over."),
            ]
        default: []
        }
    }

    static func hip(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .quads: [.init("leg-extension", "Works your quads while your hip stays still.")]
        case .glutes:
            [
                .init("dumbbell-glute-bridge", "A short move that never bends your hip deeply."),
                .init("barbell-glute-bridge", "A short move that never bends your hip deeply."),
            ]
        case .hamstrings:
            [
                .init("lying-leg-curl", "Works your hamstrings without bending at the hip."),
                .init("seated-leg-curl", "Works your hamstrings while your hip stays still."),
            ]
        default: []
        }
    }

    static func knee(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .quads:
            [
                .init("smith-machine-box-squat", "Sit back to a box, so your knees travel less."),
                .init("goblet-box-squat", "Sit back to a box, so your knees travel less."),
                .init("dumbbell-box-squat", "Sit back to a box, so your knees travel less."),
            ]
        case .glutes:
            [
                .init("barbell-hip-thrust", "Works your glutes while your knees barely move."),
                .init("machine-hip-thrust", "Works your glutes while your knees barely move."),
                .init("dumbbell-glute-bridge", "Works your glutes while your knees barely move."),
            ]
        case .hamstrings:
            [
                .init("romanian-deadlift", "Your knees stay almost straight the whole way."),
                .init("dumbbell-romanian-deadlift", "Your knees stay almost straight the whole way."),
            ]
        case .calves: [.init("standing-calf-raise", "Your knees stay straight the whole way.")]
        default: []
        }
    }

    static func ankle(_ muscle: Muscle) -> [EasierLift] {
        switch muscle {
        case .calves: [.init("seated-calf-raise", "Go light, and stop before the deep stretch at the bottom.")]
        default: []
        }
    }
}
