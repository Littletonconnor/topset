import DesignSystem
import SwiftUI

/// Offered on Home when no AI is connected, as when setup skipped Connect
/// your AI: says what an AI does with the log, opens the same three connect
/// screens, and can be put away for good.
struct ConnectAICard: View {
    let onConnect: () -> Void
    let onDismiss: () -> Void

    private static let detail: LocalizedStringKey =
        "Claude or ChatGPT reads your training, builds your program and checks in on your progress. You approve every change."

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel("Your AI")
                    Text("Connect your AI")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                    Text(Self.detail)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: Space.s2) {
                    Button("Connect", systemImage: "sparkles", action: onConnect)
                        .buttonStyle(.pillProminent)
                    Button("Not now", action: onDismiss)
                        .buttonStyle(.borderless)
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(Palette.ink2)
                        .frame(minHeight: HitTarget.min)
                }
            }
        }
    }
}

#Preview {
    ConnectAICard {
    } onDismiss: {
    }
    .padding()
    .background(Palette.bg)
}
