import SwiftUI

/// A lift the lifter took out of their gym, in a search for its name: one tap
/// adds it back, then it can be picked like any other.
public struct RemovedLiftRow: View {
    private let exerciseID: String
    private let name: String
    private let detail: String
    private let onAddBack: () -> Void

    public init(_ exerciseID: String, name: String, detail: String, onAddBack: @escaping () -> Void) {
        self.exerciseID = exerciseID
        self.name = name
        self.detail = detail
        self.onAddBack = onAddBack
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 40).opacity(0.5)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            Button("Add back", action: onAddBack)
                .buttonStyle(.pillProminent)
                .accessibilityLabel(Text("Add back \(name)"))
        }
        .listRowBackground(Palette.surface1)
    }
}

#Preview {
    List {
        RemovedLiftRow("back-squat", name: "Smith Machine Squat", detail: "Legs · Smith machine") {}
    }
}
