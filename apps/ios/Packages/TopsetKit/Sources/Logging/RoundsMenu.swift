import DesignSystem
import Store
import SwiftUI
import Training

/// "3 rounds, 15 s rest": how many rounds of a HIIT workout, and its two rests.
struct RoundsMenu: View {
    @Binding var plan: HIITPlan

    private static let moveRests = [0, 10, 15, 20, 30, 45, 60, 90]
    private static let roundRests = [0, 30, 45, 60, 90, 120, 180]

    var body: some View {
        Menu {
            Picker("Rounds", selection: $plan.rounds) {
                ForEach(1...10, id: \.self) { Text("^[\($0) round](inflect: true)").tag($0) }
            }
            .pickerStyle(.menu)
            if plan.moves.count > 1 { rests("Rest between moves", Self.moveRests, $plan.moveRest) }
            if plan.rounds > 1 { rests("Rest between rounds", Self.roundRests, $plan.roundRest) }
        } label: {
            HStack(spacing: Space.s1) {
                Text(verbatim: Self.summary(plan))
                Image(systemName: "chevron.up.chevron.down").font(.topsetLabel)
            }
            .font(.topsetHeadline)
            .foregroundStyle(Palette.accentText)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
    }

    private func rests(_ title: LocalizedStringKey, _ choices: [Int], _ value: Binding<Int>) -> some View {
        Picker(title, selection: value) {
            ForEach(choices, id: \.self) { Text(verbatim: Self.rest($0)).tag($0) }
        }
        .pickerStyle(.menu)
    }

    /// "3 rounds, 15 s rest", "1 round, no rest". One move alone rests only between its rounds.
    static func summary(_ plan: HIITPlan) -> String {
        let rounds = plan.rounds == 1 ? String(localized: "1 round") : String(localized: "\(plan.rounds) rounds")
        let rest = plan.moves.count > 1 ? plan.moveRest : plan.roundRest
        guard rest > 0 else { return String(localized: "\(rounds), no rest") }
        return String(localized: "\(rounds), \(rest) s rest")
    }

    /// "No rest", "0:15".
    private static func rest(_ seconds: Int) -> String {
        seconds == 0 ? String(localized: "No rest") : timeText(Double(seconds))
    }
}
