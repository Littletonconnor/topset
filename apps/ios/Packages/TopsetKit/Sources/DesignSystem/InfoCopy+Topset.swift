import Foundation

// How Topset itself works: rounding, AI access, versions and check-ins.
extension InfoCopy {
    /// Plates owned in pairs, and how suggested weights round to them.
    static var plates: InfoCopy {
        InfoCopy(
            title: String(localized: "Plates and rounding"),
            answer: String(
                localized:
                    "Every suggested weight rounds to one you can build from the bar and plates you own. Tell Topset what you have and it never asks for a load you can't make."
            ),
            sections: [
                InfoSection(
                    String(localized: "Plates come in pairs"),
                    String(localized: "Turn a size on when you own two of it, one for each side of the bar.")
                ),
                InfoSection(
                    String(localized: "Everything else"),
                    String(
                        localized:
                            "Dumbbells, machines and cables round to their own steps. Set them for each gym in Units and equipment."
                    )
                ),
                InfoSection(
                    String(localized: "More than one gym"),
                    String(
                        localized:
                            "Each gym keeps its own bar and plates. Weights round to your default gym."
                    )
                ),
            ],
            sources: []
        )
    }

    /// What a connected AI reads, drafts and never touches.
    static var aiAccess: InfoCopy {
        InfoCopy(
            title: String(localized: "What your AI can do"),
            answer: String(
                localized:
                    "Your AI reads your training and drafts changes for you to review. Nothing it drafts goes live until you accept it, and it can never change a logged set."
            ),
            sections: [
                InfoSection(
                    String(localized: "It reads"),
                    String(
                        localized:
                            "Your workouts, sets, notes, programs and their versions. Health data only when you turn on Health for that connection."
                    )
                ),
                InfoSection(
                    String(localized: "It drafts"),
                    String(
                        localized:
                            "Programs, changes to a program or a single day, notes and progress reports. Each draft waits in Topset for you."
                    )
                ),
                InfoSection(
                    String(localized: "You stay in charge"),
                    String(
                        localized:
                            "Undo anything it changed from the change log. Disconnect it in You › AI connections and it stops reading your training."
                    )
                ),
            ],
            sources: []
        )
    }

    /// Program versions, who made each, and undo.
    static var versions: InfoCopy {
        InfoCopy(
            title: String(localized: "Versions and undo"),
            answer: String(
                localized:
                    "Every change to a program saves a new version, with who made it and why. Undo any version from the change log."
            ),
            sections: [
                InfoSection(
                    String(localized: "Undo keeps history"),
                    String(
                        localized:
                            "Undo saves one more version that puts the program back. Every earlier version stays in the log."
                    )
                ),
                InfoSection(
                    String(localized: "What never changes"),
                    String(
                        localized:
                            "Sets you logged stay as you lifted them. Finished weeks keep the plan you trained."
                    )
                ),
                InfoSection(
                    String(localized: "This week only"),
                    String(
                        localized:
                            "A change for one week leaves the plan alone. Undo it from that day or the change log."
                    )
                ),
            ],
            sources: []
        )
    }

    /// The morning check-in an AI runs for Home.
    static var checkIns: InfoCopy {
        InfoCopy(
            title: String(localized: "How check-ins work"),
            answer: String(
                localized:
                    "Each morning your AI asks Topset what's due. When something new shows in your numbers, it posts one finding on Home."
            ),
            sections: [
                InfoSection(
                    String(localized: "The switches"),
                    String(localized: "They set what's due. Turn one off and your AI skips it.")
                ),
                InfoSection(
                    String(localized: "Where it runs"),
                    String(
                        localized:
                            "In your AI's own app, on your plan. Change its time or stop it there."
                    )
                ),
            ],
            sources: []
        )
    }
}
