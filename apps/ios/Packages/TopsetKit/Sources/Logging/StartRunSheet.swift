import DesignSystem
import SwiftUI

/// Start a run or walk: four tiles, and tapping one starts it after a 3-2-1.
/// Nothing to type: Topset tracks the distance and time from there, from GPS
/// outside and from steps on a treadmill. The last kind has an outline. A run
/// nothing recorded can still be typed in from Add a past run.
public struct StartRunSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("run.walking") private var lastWalking = false
    @AppStorage("run.treadmill") private var lastTreadmill = false
    let onStart: (_ walking: Bool, _ treadmill: Bool) -> Void
    let onPastRun: () -> Void

    public init(onStart: @escaping (Bool, Bool) -> Void, onPastRun: @escaping () -> Void) {
        self.onStart = onStart
        self.onPastRun = onPastRun
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s4) {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: Space.s3), GridItem(.flexible())], spacing: Space.s3
                    ) {
                        ForEach(RunKindTile.all) { tile($0) }
                    }
                    heartRate
                    Button("Add a past run") {
                        dismiss()
                        onPastRun()
                    }
                    .font(.topsetBody)
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
            }
            .background(Palette.bg)
            .navigationTitle("Run or walk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func tile(_ kind: RunKindTile) -> some View {
        let (walking, treadmill) = (kind.walking, kind.treadmill)
        let last = walking == lastWalking && treadmill == lastTreadmill
        return Button {
            lastWalking = walking
            lastTreadmill = treadmill
            dismiss()
            onStart(walking, treadmill)
        } label: {
            VStack(alignment: .leading, spacing: Space.s2) {
                Image(systemName: kind.symbol).font(.title2).foregroundStyle(Palette.accentText)
                    .frame(height: 32, alignment: .leading)
                Text(kind.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(kind.line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .padding(Space.s3)
            .cardSurface()
            .overlay {
                if last { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 2) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Starts after three seconds")
    }

    private var heartRate: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text("Heart rate").font(.topsetBody).foregroundStyle(Palette.ink)
                Text("From AirPods Pro 3, a chest strap, or a Whoop with Broadcast Heart Rate on")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        } icon: {
            Image(systemName: "heart.fill").foregroundStyle(Palette.dataHRV)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s3)
        .cardSurface()
    }
}

/// One of the four ways to go.
private struct RunKindTile: Identifiable {
    let title: LocalizedStringKey
    let line: LocalizedStringKey
    let symbol: String
    let walking: Bool
    let treadmill: Bool
    var id: String { symbol }

    static let all = [
        RunKindTile(
            title: "Outdoor run", line: "Distance from GPS", symbol: "figure.run", walking: false, treadmill: false),
        RunKindTile(
            title: "Outdoor walk", line: "Distance from GPS", symbol: "figure.walk", walking: true, treadmill: false),
        RunKindTile(
            title: "Treadmill run", line: "Distance from your steps", symbol: "figure.run.treadmill", walking: false,
            treadmill: true),
        RunKindTile(
            title: "Treadmill walk", line: "Distance from your steps", symbol: "figure.walk.treadmill", walking: true,
            treadmill: true),
    ]
}
