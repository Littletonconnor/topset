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
    @Environment(\.skyTime) private var skyTime
    /// The program changed while this was open, so the number no longer fits it.
    @State private var isOutdated = false
    @State private var picking: MuscleChoice?

    public init(find: OwnSetsFind, onClose: @escaping (_ taken: Bool) -> Void) {
        self.find = find
        self.onClose = onClose
    }

    public var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        NavigationStack {
            SkyPage(title: OwnSetsText.subject(find), light: light) { place in
                let pins = OwnSetsPins.pins(find)
                SkyHeader(.plates(pins), place: place, light: light) {
                    SkyWords(eyebrow: OwnSetsText.owner(find), title: OwnSetsText.headline(find))
                } ground: {
                    PlatePins.Names(pins, light: light)
                }
            } rest: {
                Text(verbatim: "\(OwnSetsText.proof(find)) \(OwnSetsText.lead(find))")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.s1)
                if let band = PeriodVolume.groupTargets[find.group], !isOutdated {
                    PageRow("Pick your own number") {
                        picking = .init(line: .init(group: find.group, sets: find.planned, band: band, answer: .keep))
                    }
                    .cardSurface()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose(false) }
                }
            }
            .safeAreaBar(edge: .bottom) {
                dock.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
        }
        .sheet(item: $picking) { choice in
            MuscleSetsSheet(choice: choice) { change in
                picking = nil
                if ProgramBook(context: context).pick(change, inPlaceOf: find) {
                    onClose(true)
                } else {
                    isOutdated = true
                }
            }
        }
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
