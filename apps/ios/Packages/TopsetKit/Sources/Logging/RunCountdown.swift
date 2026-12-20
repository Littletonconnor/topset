import DesignSystem
import SwiftUI

/// Three, two, one, then the run starts: time to pocket the phone. A tap
/// starts it at once.
public struct RunCountdown: View {
    let onGo: () -> Void
    @State private var left = 3

    public init(onGo: @escaping () -> Void) {
        self.onGo = onGo
    }

    public var body: some View {
        VStack(spacing: Space.s3) {
            Text(verbatim: "\(left)")
                .numberStyle(.hero)
                .foregroundStyle(Palette.ink)
                .contentTransition(.numericText(countsDown: true))
            Text("Tap to start now").font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.bg)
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
