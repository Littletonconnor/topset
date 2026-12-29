import SwiftUI

/// How far back a lift's pages look, right under their picture.
struct PeriodSwitch: View {
    var periods = ExerciseScreen.Period.allCases
    @Binding var period: ExerciseScreen.Period

    var body: some View {
        Picker("How far back", selection: $period) {
            ForEach(periods) { Text(verbatim: $0.title).tag($0) }
        }
        .pickerStyle(.segmented)
    }
}
