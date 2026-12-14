import DesignSystem
import Store
import SwiftUI

/// The step bar in the middle of the navigation bar during setup: one
/// segment for About you and one per setup step, filled up to this one.
struct SetupProgress: View {
    /// About you, then every `SetupStep`.
    static let total = SetupStep.allCases.count + 1

    /// 1 for About you; 2 for the first setup step.
    let position: Int

    init(position: Int) {
        self.position = position
    }

    init(_ step: SetupStep) {
        position = (SetupStep.allCases.firstIndex(of: step) ?? 0) + 2
    }

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(1...Self.total, id: \.self) { index in
                Capsule()
                    .fill(index <= position ? Palette.accentText : Palette.fillControl)
                    .frame(height: 4)
            }
        }
        // The bar is 4 pt tall; its accessibility frame is a full touch target.
        .frame(width: 200, height: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement()
        .accessibilityLabel(Text("Step \(position) of \(Self.total)"))
    }
}

extension View {
    /// Puts the setup step bar in the navigation bar.
    func setupProgress(_ progress: SetupProgress) -> some View {
        toolbar {
            ToolbarItem(placement: .principal) { progress }
        }
    }
}

#Preview {
    SetupProgress(.gym)
        .padding()
        .background(Palette.bg)
}
