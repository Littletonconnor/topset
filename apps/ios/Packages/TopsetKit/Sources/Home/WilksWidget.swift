import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// How strong am I for my size? Wilks, and the squat, bench press and deadlift
/// behind it as loaded bars. Off until the lifter pins it. A tap opens how it
/// compares and what each lift adds; before there is a score, one line says
/// what to log and one button does it.
struct WilksWidget: View {
    let data: HomeData
    let onRoute: (HomeRoute) -> Void

    @Query private var athletes: [Athlete]
    @Environment(\.modelContext) private var context
    @State private var showing = false

    var body: some View {
        let reading = WilksReading.reading(data, scale: Wilks.Scale(sex: athletes.first?.sex))
        let card = WilksCard(
            reading: reading, lifts: WilksLift.all(data), onLog: logBodyWeight, onScale: { setScale($0) })
        card
            .contentShape(.rect)
            .onTapGesture { showing = true }
            // Not one element: before there is a score, a button inside says what to log.
            .accessibilityElement(children: .contain)
            .accessibilityAction { showing = true }
            .sheet(isPresented: $showing) {
                WilksSheet(
                    card: card, reading: reading, age: athletes.first?.birthYear.map { year - $0 }, year: year,
                    onScale: { setScale($0) }, onBirthYear: { setBirthYear($0) })
            }
    }

    /// From the card or its page, which closes first.
    private func logBodyWeight() {
        showing = false
        onRoute(.body)
    }

    /// This calendar year, from Home's clock.
    private var year: Int { Calendar.current.component(.year, from: data.now) }

    private func setBirthYear(_ born: Int) {
        let profile = Profile(context: context)
        profile.current()?.birthYear = born
        profile.save()
    }

    private func setScale(_ scale: Wilks.Scale) {
        let profile = Profile(context: context)
        profile.current()?.sex = scale.sex
        profile.save()
    }

    /// "Log a heavy deadlift to see your Wilks".
    static func liftsSentence(_ names: [String]) -> String {
        let list = names.map { $0.lowercased() }.formatted(.list(type: .and))
        return String(localized: "Log a heavy \(list) to see your Wilks")
    }

    /// Up or down 1 point or more over 4 weeks; nothing before there are 4 weeks to compare.
    static func verdict(_ wilks: WilksReading) -> Verdict? {
        guard let change = wilks.change4w else { return nil }
        let amount = whole(abs(change))
        if change >= 1 { return .up("Up \(amount) in 4 weeks") }
        if change <= -1 { return .attention("Down \(amount) in 4 weeks") }
        return .neutral("Holding")
    }

    static func whole(_ points: Double) -> String { points.formatted(.number.precision(.fractionLength(0))) }
}

/// Choose the men's or women's scale; it is saved as the profile's sex.
struct ScaleMenu: View {
    let onPick: (Wilks.Scale) -> Void

    var body: some View {
        Menu("Choose a scale") {
            Button("Men’s") { onPick(.men) }
            Button("Women’s") { onPick(.women) }
        }
        .buttonStyle(.pillProminent)
    }
}
