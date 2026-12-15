import Foundation

// Effort and progress: how hard a set was, how weights move, and the number progress is drawn in.
extension InfoCopy {
    /// Reps in reserve, the effort scale every set can carry.
    static var rpe: InfoCopy {
        InfoCopy(
            title: String(localized: "RPE"),
            answer: String(
                localized:
                    "RPE is how many reps you had left when you racked the bar. RPE 8 means two more were there; RPE 10 means none."
            ),
            sections: [
                InfoSection(
                    String(localized: "The scale"),
                    String(
                        localized:
                            "10 is nothing left, 9 is one rep, 8 is two, 7 is three. 6 means four or more; whole numbers only."
                    )
                ),
                InfoSection(
                    String(localized: "Where to aim"),
                    String(
                        localized:
                            "Take working sets to 7 to 9: close enough to failure to grow, with your form still yours. Save 10 for the last set of a lift, if at all."
                    )
                ),
                InfoSection(
                    String(localized: "Why log it"),
                    String(
                        localized:
                            "Easy sets move your weight up sooner, grinders hold it. Leave RPE blank and Topset goes by your reps alone."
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
                    "Stay at one weight and add reps until every set hits the top of the range. Then the next session adds the smallest jump your gym allows."
            ),
            sections: [
                InfoSection(
                    String(localized: "An example"),
                    String(
                        localized:
                            "The plan says 3 × 8–10 and you get 10, 9 and 8. Same weight next time, chasing 10 on every set."
                    )
                ),
                InfoSection(
                    String(localized: "When it stalls"),
                    String(
                        localized:
                            "No gain in your estimated max for three sessions: keep adding reps. Another stall takes 5 to 10% off to build back; a third offers a swap next block."
                    )
                ),
                InfoSection(
                    String(localized: "The other rules"),
                    String(
                        localized:
                            "Fixed keeps weights where you set them. Let my AI adjust has your AI draft them, and double progression takes over after 10 days without a draft."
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

    /// Estimated one-rep max, the number every lift's trend is drawn in.
    static var e1rm: InfoCopy {
        InfoCopy(
            title: String(localized: "Estimated one-rep max"),
            answer: String(
                localized:
                    "The most you could lift for one rep, worked out from a set of several. It puts a set of 8 and a set of 5 on one scale."
            ),
            sections: [
                InfoSection(
                    String(localized: "How it's worked out"),
                    String(
                        localized:
                            "Weight × (1 + (reps + reps left) ÷ 30), from your best set of the lift. A set with no RPE counts as taken to failure."
                    )
                ),
                InfoSection(
                    String(localized: "What doesn't count"),
                    String(
                        localized:
                            "Warm-ups, and sets more than 12 reps from failure. High-rep sets give a looser number, so read the trend, not one session."
                    )
                ),
                InfoSection(
                    String(localized: "Why track it"),
                    String(
                        localized:
                            "It rises when you get stronger at any rep count. A heavier weight alone misses the week you added two reps."
                    )
                ),
            ],
            sources: [
                InfoSource(
                    "Reynolds, Gordon & Robergs", "2006 · Journal of Strength and Conditioning Research",
                    "https://www.unm.edu/~rrobergs/478RMStrengthPrediction.pdf")
            ]
        )
    }
}
