import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The number of sets a week one muscle did best on, with the lifter's own
/// months as the proof, and one tap to go back to it.
public struct OwnSetsScreen: View {
    let find: OwnSetsFind
    /// Closes it; true once the program has changed, to show what did.
    let onClose: (_ taken: Bool) -> Void

    @Environment(\.modelContext) private var context
    /// The program changed while this was open, so the number no longer fits it.
    @State private var isOutdated = false

    public init(find: OwnSetsFind, onClose: @escaping (_ taken: Bool) -> Void) {
        self.find = find
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    Text(verbatim: OwnSetsText.headline(find)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, Space.s2)
                    proof
                    Text(verbatim: OwnSetsText.lead(find)).font(.topsetBody).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .titleOnScroll(OwnSetsText.subject(find))
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose(false) }
                }
            }
            .safeAreaBar(edge: .bottom) {
                dock.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
        }
    }

    private var proof: some View {
        let words = OwnSetsText.proof(find)
        return VStack(alignment: .leading, spacing: 0) {
            GainStacks(
                find.shown.map { stretch in
                    GainStacks.Stack(
                        gain: stretch.lbMonth, gainText: OwnSetsText.gain(stretch),
                        sets: String(localized: "\(stretch.sets) sets"), when: OwnSetsText.when(stretch),
                        isBest: stretch == find.best)
                })
            Text("\(Text(verbatim: words.lift).fontWeight(.semibold).foregroundStyle(Palette.ink)) \(words.rest)")
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var dock: some View {
        VStack(spacing: Space.s2) {
            if isOutdated {
                Notice(
                    .attention, title: Text("Your program has changed"),
                    detail: Text("Close this, and your week shows what fits it now."))
                PrimaryButton("Close") { onClose(false) }
            } else {
                PrimaryButton(OwnSetsText.button(find), detail: nil) {
                    if ProgramBook(context: context).goBack(to: find) { onClose(true) } else { isOutdated = true }
                }
                SecondaryButton("Not now") {
                    ProgramBook(context: context).turnDown(find)
                    onClose(false)
                }
            }
        }
    }
}
