import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter's own trail, filling the screen: their pin as far up the path
/// as this week's minutes, the flag at their target, and one panel with what
/// is left and Start cardio.
struct CardioTargetScreen: View {
    /// Opens Cardio.
    let onStart: () -> Void
    /// The target just removed, so Train can offer Undo.
    let onRemove: (Int) -> Void

    @AppStorage(CardioTargetWeek.key) private var target = 0
    /// This week's workouts, so a run just saved moves the pin.
    @Query private var recent: [Workout]
    @State private var week = CardioTargetWeek()
    @State private var covered: CGFloat = 200
    @State private var isSetting = false
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.liveBarShown) private var liveBarShown
    @Environment(\.skyTime) private var skyTime

    init(onStart: @escaping () -> Void, onRemove: @escaping (Int) -> Void) {
        self.onStart = onStart
        self.onRemove = onRemove
        _recent = Query(WorkoutQuery.completed(in: WeekDays(containing: .now).interval))
    }

    var body: some View {
        let trail = OwnTrail(minutes: week.minutes, target: max(target, 1))
        let now = skyTime ?? .now
        let light = trail.light(at: now)
        trail.valley(at: now, covered: covered)
            .clearStatusBar(on: light)
            .ignoresSafeArea()
            .picturePanel(covered: $covered) { panel }
            .navigationTitle("This week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
            .toolbar {
                // In the sky's own ink: the app's is black on a night sky in light mode.
                ToolbarItem(placement: .principal) {
                    Text("This week").font(.topsetHeadline).foregroundStyle(light.ink)
                }
                ToolbarItem(placement: .primaryAction) {
                    MoreMenu {
                        Button("Change target", systemImage: "slider.horizontal.3") { isSetting = true }
                        Button("Remove target", systemImage: "trash", role: .destructive, action: remove)
                    }
                }
            }
            .sheet(isPresented: $isSetting) { CardioTargetSheet(usual: week.usual) }
            .onChange(of: recent.reduce(recent.count) { $0 + $1.rev }, initial: true) {
                week = CardioTargetWeek.read(in: context)
            }
    }

    private var panel: some View {
        let text = CardioTargetText(week, target: target)
        return Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: text.title).font(.topsetTitle1).foregroundStyle(Palette.ink)
                    Text(verbatim: text.progressAndDays)
                        .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                .accessibilityElement(children: .combine)
                if !liveBarShown {
                    CardButton("Start cardio", systemImage: "play.fill", action: onStart)
                }
            }
        }
    }

    private func remove() {
        let old = target
        dismiss()
        target = 0
        onRemove(old)
    }
}
