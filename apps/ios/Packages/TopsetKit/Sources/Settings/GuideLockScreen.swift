import DesignSystem
import SwiftUI
import Training

/// The Lock Screen during a rest: the countdown, and the next set with its
/// plates and check. Dark in both themes, as a Lock Screen is.
struct GuideLockScreen: View {
    private var isMetric: Bool { WeightUnit.current == .kilograms }

    var body: some View {
        VStack(spacing: Space.s5) {
            Text(verbatim: "9:41").font(.topsetLargeTitle).monospacedDigit().foregroundStyle(Palette.ink)
            VStack(spacing: Space.s3) {
                HStack {
                    Text("Rest").font(.topsetHeadline)
                    Spacer(minLength: 0)
                    Text(verbatim: "1:48").numberStyle(.md)
                }
                HStack(spacing: Space.s3) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Next · Bench Press, set 2 of 3").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        HStack(spacing: Space.s2) {
                            Text(verbatim: "\(GuidePicture.load(lb: 135, kg: 60)) × 10").font(.topsetTitle2)
                                .monospacedDigit()
                            BarGlyph(plates: [WeightPlate(isMetric ? 20 : 45, metric: isMetric)])
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.onAccent)
                        .frame(width: HitTarget.min, height: HitTarget.min)
                        .background(Palette.accent, in: .circle)
                }
            }
            .foregroundStyle(Palette.ink)
            .padding(Space.s4)
            // The land the live workout stands in, dark enough for grey words.
            .background { Landscape(light: .night).overlay(Color.black.opacity(0.42)) }
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
        .padding(Space.s4)
        .background {
            LinearGradient(
                colors: [Palette.accent.opacity(0.45), Palette.accent.opacity(0.1)], startPoint: .top,
                endPoint: .bottom)
        }
        .background(Palette.bg)
        .clipShape(.rect(cornerRadius: Radius.xl))
        .environment(\.colorScheme, .dark)
    }
}
