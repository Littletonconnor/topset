import DesignSystem
import Store
import SwiftUI

/// On Workout complete: the week's bar as it was, then the plate for the
/// workout just finished slides on, lettered with its name. A new best gives
/// it a gold band, and the week's last planned workout puts the clip on. The
/// program's next workout is named under the bar.
struct OwnBarAfterWorkout: View {
    let week: FinishWeek
    /// "Next: Lower A, Wednesday".
    var next: String?

    @State private var landed = false

    var body: some View {
        let plates = Self.plates(week, landed: landed)
        VStack(alignment: .leading, spacing: Space.s3) {
            WeekLoadBar(plates: plates, planned: week.planned)
                .cardSurface()
                .clipShape(.rect(cornerRadius: Radius.xl))
            if let next {
                Text(verbatim: next).font(.topsetBody).foregroundStyle(Palette.ink).padding(.horizontal, Space.s1)
            }
        }
        .onAppear { landed = true }
    }

    /// The week's plates, without today's until it lands.
    static func plates(_ week: FinishWeek, landed: Bool) -> [LoadedBar.Plate] {
        week.plates.filter { landed || !$0.isToday }.map { plate in
            LoadedBar.Plate(color: .blue, name: plate.name, gold: plate.newBest)
        }
    }
}
