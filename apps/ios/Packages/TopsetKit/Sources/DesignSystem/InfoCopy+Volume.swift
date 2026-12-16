import Foundation

// Volume and recovery: how much to train and when to back off.
extension InfoCopy {
    /// Weekly hard sets per muscle against each muscle's band.
    static var weeklySets: InfoCopy {
        InfoCopy(
            title: String(localized: "Sets per muscle"),
            answer: String(
                localized:
                    "Most muscles grow best on 10 to 20 hard sets a week. Inside the shaded band, more sets still add growth, with smaller returns."
            ),
            sections: [
                InfoSection(
                    String(localized: "What counts"),
                    String(
                        localized:
                            "A hard set is a working set at RPE 7 or higher; unrated working sets count, warm-ups don't. A helper muscle, like triceps on bench, gets half a set."
                    )
                ),
                InfoSection(
                    String(localized: "Why the bands differ"),
                    String(
                        localized:
                            "Arms are biceps plus triceps, 16 to 36; shoulders are three delts, 16 to 52. Squats, hinges and presses train glutes and core, so their own sets are optional."
                    )
                ),
                InfoSection(
                    String(localized: "Under or over"),
                    String(
                        localized:
                            "Under the band, add 2 sets a week; for strength, the low end is enough. Past the top of the band, fatigue climbs faster than growth."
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
                    "Pelland et al.", "2026 · Sports Medicine · 67 studies",
                    "https://pubmed.ncbi.nlm.nih.gov/41343037/"),
            ]
        )
    }
}
