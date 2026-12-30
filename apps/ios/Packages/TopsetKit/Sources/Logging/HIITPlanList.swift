import DesignSystem
import Store
import SwiftUI

/// The workout before it starts: how long it takes, its rounds and rests, and a picture for each move. Tap one to
/// change it, hold and drag to move it, swipe to delete it.
struct HIITPlanList: View {
    @Binding var plan: HIITPlan
    let onEdit: (HIITMove) -> Void
    let onStart: () -> Void

    var body: some View {
        List {
            Group {
                header
                ForEach(plan.moves) { move in
                    Button {
                        onEdit(move)
                    } label: {
                        MoveCard(
                            move.name, detail: move.detail, note: move.note, drawing: move.exerciseID,
                            size: .wide(112))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Changes its weight, time and note")
                }
                .onMove { plan.moves.move(fromOffsets: $0, toOffset: $1) }
                .onDelete { plan.moves.remove(atOffsets: $0) }
            }
            .listRowInsets(EdgeInsets(top: Space.s1, leading: Space.s4, bottom: Space.s1, trailing: Space.s4))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Start", systemImage: "play.fill", action: onStart)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                length
                Spacer(minLength: Space.s3)
                RoundsMenu(plan: $plan)
            }
            VStack(alignment: .leading, spacing: 0) {
                length
                RoundsMenu(plan: $plan)
            }
        }
    }

    private var length: some View {
        Text("\(plan.minutes) min").font(.topsetTitle1).foregroundStyle(Palette.ink).monospacedDigit()
            .accessibilityAddTraits(.isHeader)
    }
}
