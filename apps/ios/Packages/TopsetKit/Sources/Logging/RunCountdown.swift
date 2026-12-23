import DesignSystem
import SwiftUI
import Training

/// Three, two, one, then the run or walk starts: time to pocket the phone. The
/// lifter is off already, across the land in the light of the hour. A tap
/// starts it at once.
public struct RunCountdown: View {
    let walking: Bool
    let treadmill: Bool
    let onGo: () -> Void
    @State private var left = 3

    public init(walking: Bool, treadmill: Bool, onGo: @escaping () -> Void) {
        self.walking = walking
        self.treadmill = treadmill
        self.onGo = onGo
    }

    public var body: some View {
        let light = TrailLight(at: .now)
        VStack(spacing: Space.s3) {
            Text(verbatim: "\(left)")
                .numberStyle(.hero)
                .foregroundStyle(light.ink)
                .contentTransition(.numericText(countsDown: true))
            Text("Tap to start now").font(.topsetCallout).foregroundStyle(light.ink)
        }
        // In the sky, above the lifter.
        .padding(.top, 120)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background {
            LiftScene(RunExercises.logged(walking: walking, treadmill: treadmill), light: light, share: 0.5)
                .clearStatusBar(on: light)
                .ignoresSafeArea()
        }
        .contentShape(.rect)
        .onTapGesture(perform: onGo)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: Text("Start now"), onGo)
        .cue(.lightTap, trigger: left)
        .task {
            while left > 1 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                Motion.animate(.number) { left -= 1 }
            }
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            onGo()
        }
    }
}
