import SwiftUI

/// The gallery's cards, card buttons and markers, with fixed content.
extension ComponentGallery {
    @MainActor static var cardButtons: some View {
        VStack(spacing: Space.s2) {
            CardButton("Start Squat day", systemImage: "play.fill") {}
            CardButton("Train anyway", .tinted) {}
            HStack(spacing: Space.s2) {
                CardButton("Accept") {}
                CardButton("Edit first", .gray) {}
            }
        }
    }

    @MainActor static var emptyCard: some View {
        EmptyCard(
            systemImage: "list.bullet", title: "Plan your training",
            message: "A program sets each week’s workouts and adds weight when your reps say you’re ready."
        ) {
            CardButton("Build it yourself", systemImage: "pencil") {}
            CardButton("Ask Claude", .gray) {}.leading(AIMark(client: "claude", size: 24))
        }
    }

    @MainActor static var proposalCards: some View {
        VStack(spacing: Space.s3) {
            ProposalCard(
                .full, author: "Claude", kind: "new program", title: "Strength 5-Day",
                meta: "8 weeks · 5 days a week", reason: "Eight weeks of strength across five days.",
                time: "2h ago"
            ) {}
            ProposalCard(.compact, author: "Claude", kind: "change to today", title: "Lighter day") {}
        }
    }

    @MainActor static var notices: some View {
        VStack(spacing: Space.s3) {
            Notice(.info, title: Text(verbatim: "Copied from Upper/Lower"), detail: Text(verbatim: "Edit any day."))
            Notice(.problem, title: Text(verbatim: "That code has expired"), detail: Text(verbatim: "Send a new one."))
            {
                Button("Resend") {}.buttonStyle(.pill)
            }
        }
    }

    @MainActor static var markers: some View {
        HStack(spacing: Space.s3) {
            StepNumber(1)
            StepNumber(2, quiet: true)
            StepNumber(letter: "A")
            DoneCheck()
            DoneCheck(false)
            AIMark(client: "claude", size: 24)
        }
    }
}
