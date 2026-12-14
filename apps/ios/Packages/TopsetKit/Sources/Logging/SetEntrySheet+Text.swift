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
        case .reps, .time, .distance:
            guard let last = context.lastTime, context.columns.isComplete(last, needsWeight: false) else { return nil }
            var figure = context.columns.figure(of: last)
            if context.columns.isCardio, let metres = last.distanceM, let seconds = last.durationS,
                let pace = Piece(metres: metres, seconds: seconds, scale: entry.scale ?? .long).paceText()
            {
                figure += " · \(pace)"
            }
            return String(localized: "Set \(context.label) last time: \(figure)")
        case .rpe:
            return String(localized: "How many more reps could you have done?")
        }
    }

    func name(of field: SetEntry.Field) -> LocalizedStringKey {
        switch field {
        case .weight:
            if context.columns.columns.contains(.load(.assist)) { return "Help" }
            return needsWeight ? "Weight" : "Added"
        case .reps: return "Reps"
        case .time: return "Time"
        case .distance: return "Distance"
        case .rpe: return "RPE"
        }
    }

    /// What a field shows while typing: "240", "8", "1:30", "40".
    func text(of field: SetEntry.Field) -> String {
        switch field {
        case .weight: entry.weight
        case .reps: entry.reps
        case .time: entry.timeText
        case .distance: entry.distance
        case .rpe: entry.rpeText
        }
    }

    /// The unit after a field's number: "lb", "yd"; none for reps and time.
    func unit(of column: SetColumns.Column) -> String? {
        switch column {
        case .load: WeightUnit.current.symbol
        case .distance(let scale): scale.symbol().rawValue
        case .reps, .time: nil
        }
    }

    /// The plan's range for a field: "4–6" reps, "0:30–1:00", "40–60".
    func range(of field: SetEntry.Field) -> String? {
        guard let exercise = context.set.exercise else { return nil }
        switch field {
        case .reps:
            guard let range = exercise.repRange else { return nil }
            let low = Int(range.min)
            let high = Int(range.max)
            return low == high ? "\(low)" : "\(low)–\(high)"
        case .time:
            guard let range = exercise.measure?.seconds else { return nil }
            return range.min == range.max ? timeText(range.min) : "\(timeText(range.min))–\(timeText(range.max))"
        case .distance:
            guard let range = exercise.measure?.distanceM, let scale = entry.scale else { return nil }
            let low = groupedDistance(range.min, scale)
            return range.min == range.max ? low : "\(low)–\(groupedDistance(range.max, scale))"
        case .weight, .rpe:
            return nil
        }
    }

    private func groupedDistance(_ metres: Double, _ scale: DistanceUnit) -> String {
        decimalText(scale.value(ofMetres: metres))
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

    /// "240 × 5 @ 8", "1:30", "70 × 40 yd", what Log will save.
    var figure: String {
        guard canLog else {
            return needsWeight && loadsWeight && entry.loadLb == nil ? String(localized: "add a weight") : ""
        }
        var typed = entry.input
        if !loadsWeight { typed.loadLb = nil }
        let rpe = context.asksRPE ? entry.rpe.map { " @ \(decimalText($0))" } ?? "" : ""
        return context.columns.figure(of: typed) + rpe
    }
}
