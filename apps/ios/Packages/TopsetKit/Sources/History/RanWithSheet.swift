import Contracts
import DesignSystem
import Store
import SwiftUI

/// Pick friends who ran this run with the lifter. Friends whose own run
/// started within 30 minutes come first. Each gets one ask; the link shows
/// once they say yes.
struct RanWithSheet: View {
    let run: RunSummary
    let friends: [FriendRecord]
    /// Friends already asked or linked on this run.
    let named: Set<String>
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var nearby: [String] = []
    @State private var picked: Set<String> = []
    @State private var sending = false
    @State private var refusal: String?

    /// Nearby first, in the order the server found them, then the rest as listed.
    private var ordered: [FriendRecord] {
        let open = friends.filter { !named.contains($0.athleteID) }
        let near = nearby.compactMap { id in open.first { $0.athleteID == id } }
        return near + open.filter { !nearby.contains($0.athleteID) }
    }

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        run.exerciseID, title: Text("Better together"),
                        detail: Text(run.startedAt, format: .dateTime.weekday(.wide).hour().minute()), size: .strip,
                        light: TrailLight(at: run.startedAt)))
                Section {
                    ForEach(ordered) { person in
                        Toggle(isOn: binding(person.athleteID)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: person.displayName).font(.topsetBody)
                                if nearby.contains(person.athleteID) {
                                    Text("Ran at the same time").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                                }
                            }
                        }
                    }
                } footer: {
                    Text(
                        verbatim: refusal
                            ?? String(localized: "Each friend gets one ask. It shows here once they say yes."))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Ran with")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: send).accessibilityLabel("Ask").disabled(picked.isEmpty || sending)
                }
            }
            .task { nearby = await sync.runNearby(run.workoutID) }
        }
    }

    private func binding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { picked.contains(id) },
            set: { on in
                if on { picked.insert(id) } else { picked.remove(id) }
            })
    }

    private func send() {
        sending = true
        Task {
            refusal = Self.problem(await sync.askRanWith(run.workoutID, friendIDs: Array(picked)))
            sending = false
            if refusal == nil { dismiss() }
        }
    }

    /// What a step's answer says to the lifter, or nil when it went through.
    static func problem(_ answer: SyncService.StepAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to run with friends.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
