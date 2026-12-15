import Foundation

// Volume and recovery: how much to train and when to back off.
extension InfoCopy {
    /// Weekly hard sets per muscle against each muscle's band.
    static var weeklySets: InfoCopy {
        InfoCopy(
            title: String(localized: "Sets per muscle"),
            answer: String(
                localized:
                    "Give most muscle groups 6 to 16 hard sets a week, arms and shoulders more. Inside the shaded band is enough to grow."
            ),
            sections: [
                InfoSection(
                    String(localized: "What counts"),
                    String(
                        localized:
                            "Working sets at RPE 7 or harder count, unrated ones too; warm-ups don't. A muscle that only helps, like triceps on bench, gets half a set."
                    )
                ),
                InfoSection(
                    String(localized: "Why the bands differ"),
                    String(
                        localized:
                            "Arms are biceps and triceps together, 16 to 28; shoulders are three delts, 18 to 36. Squats and deadlifts already train hamstrings, glutes and calves, so 6 to 12 of their own is plenty."
                    )
                ),
                InfoSection(
                    String(localized: "Under or over"),
                    String(
                        localized:
                            "Under it, add a set or two; for strength, the low end is enough. Over is fine for a few weeks if you recover well."
                    )
                ),
            ],
            sources: [
                InfoSource(
                    "Schoenfeld, Ogborn & Krieger", "2017 · Journal of Sports Sciences · 15 studies",
                    "https://doi.org/10.1080/02640414.2016.1210197"),
                InfoSource(
                    "Schoenfeld et al.", "2019 · Medicine & Science in Sports & Exercise",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC6303131"),
                InfoSource(
                    "Baz-Valle et al.", "2022 · Journal of Human Kinetics",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC8884877"),
                InfoSource(
                    "Pelland et al.", "2024 · SportRxiv preprint · 67 studies",
                    "https://sportrxiv.org/index.php/server/preprint/view/460"),
            ]
        )
    }

    /// The planned light week in a program.
    static var deload: InfoCopy {
        InfoCopy(
            title: String(localized: "Deload"),
            answer: String(
                localized:
                    "A deload is a planned easy week: one set fewer on each lift and 10% less weight. You come back fresh and push again."
            ),
            sections: [
                InfoSection(
                    String(localized: "When"),
                    String(
                        localized:
                            "Every 5 to 6 hard weeks. Topset offers one sooner when two or more lifts stall in the same week."
                    )
                ),
                InfoSection(
                    String(localized: "How it should feel"),
                    String(
                        localized:
                            "Easy. Leave four or more reps in the tank on every set and skip the records."
                    )
                ),
                InfoSection(
                    String(localized: "Why"),
                    String(
                        localized:
                            "Fatigue builds quicker than you feel it. A light week clears it and keeps the strength you built."
                    )
                ),
            ],
            sources: [
                InfoSource(
                    "Bell et al.", "2023 · Sports Medicine – Open · deload consensus",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC10511399/"),
                InfoSource(
                    "Coleman et al.", "2024 · PeerJ · a deload week in trained lifters",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC10809978/"),
            ]
        )
    }
}
