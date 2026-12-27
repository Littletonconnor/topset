import Contracts
import DesignSystem
import Store
import SwiftUI

/// What a new challenge is to: how many push-ups, how much of the deck, which
/// lift at which weight, or how far. Nothing for a kind with nothing to pick.
struct RaceAimCard: View {
    let kind: Race.Kind
    @Binding var aim: RaceAim
    let lifts: [SharedLiftRecord]
    let friends: [String]

    var body: some View {
        switch kind {
        case .pushUps:
            sizes("Push-ups", RaceAim.pushUps, picked: $aim.target) { "\($0)" }
        case .deck:
            sizes("Deck", RaceAim.decks, picked: $aim.target) { cards in
                switch cards {
                case 13: String(localized: "Quarter")
                case 26: String(localized: "Half")
                default: String(localized: "Full deck")
                }
            }
        case .firstMiles:
            sizes("Distance", RaceAim.distances(), picked: $aim.metres) { FriendsText.distance($0, tenths: true) }
        case .mostReps: liftAndLoad
        case .lift: sharedLift
        default: EmptyView()
        }
    }

    private func sizes<Size: Hashable>(
        _ title: LocalizedStringKey, _ sizes: [Size], picked: Binding<Size?>, name: @escaping (Size) -> String
    ) -> some View {
        Picker(title, selection: picked) {
            ForEach(sizes, id: \.self) { Text(verbatim: name($0)).tag(Optional($0)) }
        }
        .pickerStyle(.segmented)
        .padding(Space.s4)
        .cardSurface()
    }

    private var liftAndLoad: some View {
        VStack(spacing: 0) {
            menu("Lift", RaceAim.lifts, picked: $aim.exerciseID, name: Catalog.name)
            Divider().padding(.leading, Space.s4)
            menu("Weight", RaceAim.loads(), picked: $aim.loadLb) { RaceAim.load($0) }
        }
        .cardSurface()
    }

    private func menu<Choice: Hashable>(
        _ title: LocalizedStringKey, _ choices: [Choice], picked: Binding<Choice?>, name: @escaping (Choice) -> String
    ) -> some View {
        SideBySide {
            Text(title).font(.topsetBody).foregroundStyle(Palette.ink)
        } trailing: {
            Picker(title, selection: picked) {
                ForEach(choices, id: \.self) { Text(verbatim: name($0)).tag(Optional($0)) }
            }
            .labelsHidden()
            .tint(Palette.accentText)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 52)
    }

    private var sharedLift: some View {
        NavigationLink {
            RaceLiftPicker(friends: friends, lifts: lifts, picked: $aim.exerciseID)
        } label: {
            HStack(spacing: Space.s2) {
                SideBySide {
                    Text("Lift").font(.topsetBody).foregroundStyle(Palette.ink)
                } trailing: {
                    Text(verbatim: aim.exerciseID.map(Catalog.name) ?? String(localized: "Pick a lift"))
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink2)
                }
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
