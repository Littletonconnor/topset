import Contracts
import DesignSystem
import SwiftUI
import Training

/// Choose lifts for the Est. max card: every lift with an est. max, the
/// most-trained first, each with its drawing and number. A tap adds or
/// removes a lift and saves at once. Up to three; the card keeps at least one.
struct ChooseLiftsList: View {
    let data: HomeData
    let onChange: ([String]) -> Void
    @State private var chosen: [String]

    init(data: HomeData, widget: BuiltInWidget, onChange: @escaping ([String]) -> Void) {
        self.data = data
        self.onChange = onChange
        _chosen = State(initialValue: data.strengthLifts(widget).map(\.exerciseID))
    }

    var body: some View {
        List {
            Section {
                ForEach(data.liftRanking.compactMap { data.lifts[$0] }, id: \.exerciseID) { lift in
                    row(lift)
                }
            } footer: {
                Text("Up to three. Your most-trained lifts come first.")
            }
        }
        .navigationTitle("Choose lifts")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ lift: HomeData.Lift) -> some View {
        let on = chosen.contains(lift.exerciseID)
        return Button {
            chosen = Self.toggle(lift.exerciseID, in: chosen)
            onChange(chosen)
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(lift.exerciseID, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: lift.name).font(.topsetBody).foregroundStyle(Palette.ink)
                    Text(verbatim: loadLabel(lift.e1rmLb, whole: true)).font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                Image(systemName: "checkmark").font(.body.weight(.semibold)).foregroundStyle(Palette.accentText)
                    .opacity(on ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!Self.canToggle(lift.exerciseID, in: chosen))
        .accessibilityAddTraits(on ? .isSelected : [])
        .cue(.selection, trigger: on)
    }

    /// Adds the lift at the end, or takes it out.
    static func toggle(_ id: String, in chosen: [String]) -> [String] {
        guard canToggle(id, in: chosen) else { return chosen }
        return chosen.contains(id) ? chosen.filter { $0 != id } : chosen + [id]
    }

    /// A lift can come off while another stays, and go on while there's room.
    static func canToggle(_ id: String, in chosen: [String]) -> Bool {
        chosen.contains(id) ? chosen.count > 1 : chosen.count < BuiltInWidget.maxLifts
    }
}

/// Choose lifts on its own, from the Est. max card's long-press menu.
struct ChooseLiftsSheet: View {
    let data: HomeData
    let widget: BuiltInWidget
    let onChange: ([String]) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ChooseLiftsList(data: data, widget: widget, onChange: onChange)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done", systemImage: "checkmark") { dismiss() }.buttonStyle(.glassProminent)
                    }
                }
        }
    }
}
