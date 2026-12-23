import Foundation

// Effort and progress: how hard a set was, how weights move, and the number progress is drawn in.
extension InfoCopy {
    /// Reps in reserve, the effort scale every set can carry.
    static var rpe: InfoCopy {
        InfoCopy(
            title: String(localized: "RPE"),
            answer: String(
                localized:
                    "Topset’s RPE counts reps in reserve: how many more clean reps you had left. RPE 8 means two left; RPE 10 means none."
            ),
            sections: [
                InfoSection(
                    String(localized: "The scale"),
                    String(
                        localized:
                            "10 is failure, 9 is one rep left, 8 is two, 7 is three, 6 is four or more. Whole numbers only."
                    )
                ),
                InfoSection(
                    String(localized: "Where to aim"),
                    String(
                        localized:
                            "Most working sets belong at RPE 7 to 9: close enough to failure to grow, with technique and recovery intact. Save 10 for the last set of an isolation lift."
                    )
                ),
                InfoSection(
                    String(localized: "Why log it"),
                    String(
                        localized:
                            "Sets with reps to spare earn load sooner; grinders hold it. Leave RPE blank and Topset progresses on reps alone."
                    )
                ),
            ],
            sources: [
                InfoSource(
                    "Helms et al.", "2018 · Frontiers in Physiology · RPE vs percentage loading",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC5877330"),
                InfoSource(
                    "Halperin et al.", "2022 · SportRxiv preprint · accuracy of reps in reserve",
                    "https://sportrxiv.org/index.php/server/preprint/view/67"),
            ]
        )
    }

    /// Double progression and the other rules that move weights.
    static var progression: InfoCopy {
        InfoCopy(
            title: String(localized: "How weights go up"),
            answer: String(
                localized:
                    "Double progression: hold the load and add reps until every set reaches the top of the range. Then add the smallest jump your gym allows."
            ),
            sections: [
                InfoSection(
                    String(localized: "An example"),
                    String(
                        localized:
                            "The plan says 3 × 8–10 and you hit 10, 9 and 8. Same load next workout, chasing 10 on every set."
                    )
                ),
                InfoSection(
                    String(localized: "When it stalls"),
                    String(
                        localized:
                            "Three workouts without a new estimated max is a stall. The first adds reps at the same load, or drops it if it felt harder; the second drops 5%, or 10% when 2+ reps short; the third holds and offers a swap."
                    )
                ),
                InfoSection(
                    String(localized: "The other rules"),
                    String(
                        localized:
                            "In your first year, main barbell lifts go up once every set is in range at its target effort. Fixed keeps loads where you set them; Let my AI adjust has your AI propose them."
                    )
                ),
            ],
            sources: [
                InfoSource(
                    "Plotkin et al.", "2022 · PeerJ · adding load vs adding reps",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC9528903")
            ]
        )
    }
}
