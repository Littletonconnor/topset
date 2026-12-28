import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Under a running program's week: who else runs it and how the week stands, or before anyone does, "Train
/// with a friend". One tap makes the program's link and opens the share sheet, with no form to fill in.
struct TrainTogetherRow: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var sending: SharedLink?
    @State private var naming = false
    /// The week with friends, read when the program or the friends' side changes, never in `body`.
    @State private var week: TogetherWeek?

    var body: some View {
        Group {
            if let week {
                NavigationLink(value: ProgramsPath.together) { TogetherRow(week: week) }.buttonStyle(.plain)
            } else {
                PageRow(
                    "Train with a friend", systemImage: "person.2",
                    detail: String(localized: "They get the same program"), action: send)
            }
        }
        .cardSurface()
        .sheet(item: $sending) { link in
            LinkShareSheet(link) { picture in
                LinkBook(context: context).keep(picture, for: link.url)
                onRoute(.sendNow)
            }
        }
        .asksFirstName(isPresented: $naming) { name in
            let profile = Profile(context: context)
            if let athlete = profile.current() { profile.setName(name, for: athlete) }
        } then: {
            send()
        }
        .onAppear(perform: read)
        .onChange(of: states.first?.version) { read() }
    }

    private func read() {
        week = TogetherWeek.read(in: context).flatMap { $0.programID == program.id ? $0 : nil }
    }

    /// It needs an account, so a lifter without one signs in first.
    private func send() {
        guard Profile(context: context).current()?.hasAccount == true else { return onRoute(.signIn) }
        guard Profile(context: context).current()?.isUnnamed != true else {
            naming = true
            return
        }
        sending = SharedLink(
            url: ProgramBook(context: context).link(to: program), title: TogetherText.link(to: program.name),
            scene: .program(name: program.name, lines: program.linkLines, days: program.linkDays))
        onRoute(.sendNow)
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
        content.confirmationDialog(
            Text(verbatim: TogetherText.stopTitle), isPresented: $isAsked, titleVisibility: .visible
        ) {
            Button("Stop training together", role: .destructive) {
                ProgramBook(context: context).stopTogether(program)
                onRoute(.sendNow)
            }
        } message: {
            Text(verbatim: TogetherText.stopDetail)
        }
    }
}
