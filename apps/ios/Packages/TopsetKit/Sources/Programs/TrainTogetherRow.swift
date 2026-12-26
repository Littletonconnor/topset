import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "Train with a friend" under a running program's week. One tap makes the program's link and opens the share
/// sheet, with no form to fill in.
struct TrainTogetherRow: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context
    @State private var sending: Link?

    private struct Link: Identifiable {
        let url: URL
        var id: URL { url }
    }

    var body: some View {
        PageRow("Train with a friend", systemImage: "person.2", detail: String(localized: "They get the same program"))
        {
            // It needs an account, so a lifter without one signs in first.
            guard Profile(context: context).current()?.hasAccount == true else { return onRoute(.signIn) }
            sending = Link(url: ProgramBook(context: context).link(to: program))
            onRoute(.sendNow)
        }
        .cardSurface()
        .sheet(item: $sending) { link in
            ProgramShareSheet(url: link.url, name: program.name)
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
    }
}

/// Stop training together, in a program's ⋯ menu once it has gone to a friend.
struct StopTogetherButton: View {
    let program: Program
    let action: () -> Void

    @Query private var states: [FriendsState]

    var body: some View {
        if program.hasLink || states.first?.tab.together?.programID == program.id {
            Button("Stop training together", systemImage: "person.2.slash", action: action)
        }
    }
}

extension View {
    /// Asks before a program stops being one with friends: they leave each other's week for good.
    func stopsTogether(
        _ program: Program, isAsked: Binding<Bool>, onRoute: @escaping (ProgramsRoute) -> Void
    ) -> some View {
        modifier(StopsTogether(program: program, isAsked: isAsked, onRoute: onRoute))
    }
}

private struct StopsTogether: ViewModifier {
    let program: Program
    @Binding var isAsked: Bool
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.confirmationDialog("Stop training together?", isPresented: $isAsked, titleVisibility: .visible) {
            Button("Stop training together", role: .destructive) {
                ProgramBook(context: context).stopTogether(program)
                onRoute(.sendNow)
            }
        } message: {
            Text("Your link stops working and you leave each other’s week. You each keep the program.")
        }
    }
}
