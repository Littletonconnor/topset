import SwiftUI
import Training
import WatchSync

/// The set to do now, as big as the screen allows. Double tap or Log set logs
/// it as shown; tap a number to change it with the Crown.
struct NextSetScreen: View {
    let model: WristModel
    let workout: WorkoutCopy
    let row: WorkoutCopy.Row
    let lift: WorkoutCopy.Lift
    @State private var figure: SetInput
    /// The number the Crown changes; nil leaves the Crown alone.
    @State private var field: SetColumns.Column?
    @State private var turned = 0.0
    @FocusState private var crown: Bool

    init(model: WristModel, workout: WorkoutCopy, row: WorkoutCopy.Row, lift: WorkoutCopy.Lift) {
        self.model = model
        self.workout = workout
        self.row = row
        self.lift = lift
        _figure = State(initialValue: row.figure)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(workout.place(of: row).title)
                Spacer()
                if let bpm = model.heart.bpm {
                    Label("\(bpm)", systemImage: "heart.fill")
                        .monospacedDigit()
                        .accessibilityLabel("Heart rate \(bpm)")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            numbers
            Spacer(minLength: 0)
            Button("Log set") { model.logSet(row, figure) }
                .buttonStyle(.borderedProminent)
                .handGestureShortcut(.primaryAction)
        }
        .navigationTitle(lift.name)
        .focusable(field != nil)
        .focused($crown)
        .digitalCrownRotation(
            $turned, from: -10_000, through: 10_000, by: 1, sensitivity: .low, isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: turned) { old, new in turn(by: Int(new.rounded()) - Int(old.rounded())) }
        // The phone moved this set's weight: show it, over nothing the lifter is changing.
        .onChange(of: row.figure) { if field == nil { figure = row.figure } }
    }

    private var numbers: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(lift.columns.columns.enumerated()), id: \.offset) { index, column in
                number(column, isFirst: index == 0)
            }
            if row.figure.type == .working, let target = lift.rpe {
                Text(EffortScale.current.range(target))
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
            }
        }
    }

    private func number(_ column: SetColumns.Column, isFirst: Bool) -> some View {
        Button {
            field = field == column ? nil : column
            crown = field != nil
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(lift.columns.text(column, of: figure))
                    .font(isFirst ? .system(size: 48, weight: .heavy) : .title2.bold())
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(lift.columns.title(column).lowercased())
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
            .overlay {
                RoundedRectangle(cornerRadius: 10).strokeBorder(.tint, lineWidth: field == column ? 2 : 0)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(lift.columns.title(column))
        .accessibilityValue(lift.columns.text(column, of: figure))
        .accessibilityHint("Turn the Digital Crown to change it")
        .accessibilityAdjustableAction { direction in
            field = column
            turn(by: direction == .increment ? 1 : -1)
        }
    }

    private func turn(by clicks: Int) {
        guard let field, clicks != 0, let phone = model.log.phone else { return }
        let dial = SetDial(gym: lift.gym ?? phone.gym, unit: phone.unit, loadingType: lift.loadingType)
        figure = dial.turn(figure, field, by: clicks)
    }
}
