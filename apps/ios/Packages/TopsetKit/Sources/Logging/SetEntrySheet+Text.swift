import DesignSystem
import Store
import SwiftUI
import Training

/// The words on the set sheet: title, ranges, the help line and what Log will save.
extension SetEntrySheet {
    /// One line of help for the focused field.
    @ViewBuilder
    var hint: some View {
        if let text = hintText {
            Text(verbatim: text)
                .font(.topsetFootnote)
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    var hintText: String? {
        switch entry.field {
        case .weight:
            if let load = entry.loadLb, let gym = context.gym, let plates = PlateMath.hint(loadLb: load, gym: gym) {
                return plates
            }
            guard planned == nil, context.lastTime == nil, let rpe = context.set.exercise?.rpeRange else { return nil }
            return String(localized: "First time. \(ExerciseReadout.effortHint(rpe: rpe)).")
        case .reps:
            guard let last = context.lastTime, let reps = last.reps else { return nil }
            let figure = last.loadLb.map { "\(loadText($0)) × \(reps)" } ?? "\(reps)"
            return String(localized: "Set \(context.label) last time: \(figure)")
        case .rpe:
            return String(localized: "How many more reps could you have done?")
        }
    }

    func name(of field: SetEntry.Field) -> LocalizedStringKey {
        switch field {
        case .weight: "Weight"
        case .reps: timed ? "Seconds" : "Reps"
        case .rpe: "RPE"
        }
    }

    var repRange: String? {
        guard !timed, let range = context.set.exercise?.repRange else { return nil }
        let low = Int(range.min)
        let high = Int(range.max)
        return low == high ? "\(low)" : "\(low)–\(high)"
    }

    var rpeRange: String? {
        guard let range = context.set.exercise?.rpeRange else { return nil }
        return range.min == range.max
            ? decimalText(range.max) : "\(decimalText(range.min))–\(decimalText(range.max))"
    }

    var canLog: Bool { entry.isComplete(needsWeight: needsWeight) }

    var title: String {
        let name = context.set.exercise?.name ?? ""
        return context.label.hasPrefix("W") ? "\(name) · Warm-up" : "\(name) · Set \(context.label)"
    }

    var logTitle: String {
        guard !context.set.isLogged else { return String(localized: "Save") }
        return context.label.hasPrefix("W")
            ? String(localized: "Log warm-up") : String(localized: "Log set \(context.label)")
    }

    /// "240 × 5 @ 8", what Log will save.
    var figure: String {
        guard canLog else { return needsWeight && entry.loadLb == nil ? String(localized: "add a weight") : "" }
        let reps = timed ? "\(entry.reps) s" : entry.reps
        let load = loadsWeight ? entry.loadLb.flatMap { loadFigure($0) } ?? "" : ""
        let rpe = context.asksRPE ? entry.rpe.map { " @ \(decimalText($0))" } ?? "" : ""
        return "\(load)\(reps)\(rpe)"
    }

    /// "240 × ", or "+25 × " for weight added to bodyweight; nil for none added.
    private func loadFigure(_ load: Double) -> String? {
        if needsWeight { return "\(loadText(load)) × " }
        return load > 0 ? "+\(loadText(load)) × " : nil
    }
}
