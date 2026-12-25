import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A lift that hurt, and the lifter says it's better: how heavy its next
/// workouts are, until it's back where it stopped.
public struct WayBackScreen: View {
    private let exerciseID: String
    private let onClose: () -> Void
    @Environment(\.modelContext) private var context
    /// Read once as it opens, so bringing it back never changes the page under the tap.
    @State private var lift: SoreLift?
    @State private var steps: [Double] = []

    public init(exerciseID: String, onClose: @escaping () -> Void) {
        self.exerciseID = exerciseID
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                if let lift {
                    VStack(alignment: .leading, spacing: Space.s4) {
                        Text(verbatim: SoreText.wayBack(lift)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, Space.s2)
                        if !steps.isEmpty {
                            StepStacks(steps.map { loadText($0) }).clipShape(.rect(cornerRadius: Radius.xl))
                        }
                        row(lift)
                        Text("Each workout without pain takes it up a step. If it hurts again, tap This hurts.")
                            .font(.topsetBody).foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s6)
                }
            }
            .titleOnScroll(lift?.name ?? "")
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: onClose)
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton("Bring it back") {
                    ProgramBook(context: context).bringBack(exerciseID)
                    onClose()
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .onAppear {
            guard lift == nil else { return }
            lift = SoreLift.find(exerciseID)
            steps = lift?.steps(in: context) ?? []
        }
    }

    private func row(_ lift: SoreLift) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.id, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Group {
                    if let first = steps.first {
                        Text("Starts at \(loadLabel(first))")
                    } else {
                        Text("Starts with fewer reps")
                    }
                }
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}
