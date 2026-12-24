import Foundation

// Volume and recovery: how much to train and when to back off.
extension InfoCopy {
    /// Weekly hard sets per muscle against each muscle's range.
    static var weeklySets: InfoCopy {
        InfoCopy(
            title: String(localized: "Sets per muscle"),
            answer: String(
                localized:
                    "Most muscles grow best on 10 to 20 hard sets a week. Aim for the low end first; sets past it still help, a little less each."
            ),
            sections: [
                InfoSection(
                    String(localized: "What counts"),
                    String(
                        localized:
                            "Any working set you end with 3 reps left or fewer; unrated ones count, warm-ups don't. Bench also works your triceps, so they get half a set."
                    )
                ),
                InfoSection(
                    String(localized: "Why some need more"),
                    String(
                        localized:
                            "Arms are biceps and triceps together; shoulders are front, side and back. Squats, deadlifts and presses train glutes and core, so sets just for them are optional."
                    )
                ),
                InfoSection(
                    String(localized: "Under or over"),
                    String(
                        localized:
                            "Short of it, add 2 sets a week; for strength, the low end is enough. Past the top, you get tired faster than you grow."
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
