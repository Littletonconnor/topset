import DesignSystem
import SwiftUI

/// Start a run or walk: Run or Walk, Outdoor or Treadmill, then Start. Nothing
/// to type: Topset tracks the distance and time from there. The last choice
/// comes back picked. A run nothing recorded can still be typed in from Add a
/// past run.
public struct StartRunSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("run.walking") private var walking = false
    @AppStorage("run.treadmill") private var treadmill = false
    let onStart: (_ walking: Bool, _ treadmill: Bool) -> Void
    let onPastRun: () -> Void

    public init(onStart: @escaping (Bool, Bool) -> Void, onPastRun: @escaping () -> Void) {
        self.onStart = onStart
        self.onPastRun = onPastRun
    }

    public var body: some View {
        NavigationStack {
            Form {
                choice
                heartRate
                pastRun
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(walking ? "Start a walk" : "Start a run")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton("Start", systemImage: "play.fill") {
                    dismiss()
                    onStart(walking, treadmill)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var choice: some View {
        Section {
            VStack(spacing: Space.s2) {
                Picker("Kind", selection: $walking) {
                    Text("Run").tag(false)
                    Text("Walk").tag(true)
                }
                Picker("Where", selection: $treadmill) {
                    Text("Outdoor").tag(false)
                    Text("Treadmill").tag(true)
                }
            }
            .pickerStyle(.segmented)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
    }

    private var heartRate: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Heart rate").foregroundStyle(Palette.ink)
                    Text("From AirPods Pro 3, Powerbeats Pro 2 or a Bluetooth chest strap you wear")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                Image(systemName: "heart").foregroundStyle(Palette.ink2)
            }
        } footer: {
            Text(footer)
        }
    }

    private var pastRun: some View {
        Section {
            Button("Add a past run") {
                dismiss()
                onPastRun()
            }
        }
    }

    private var footer: LocalizedStringKey {
        treadmill
            ? "Time and heart rate run live. Type the treadmill's distance when you finish."
            : "Keep the phone with you; it can stay locked in a pocket."
    }
}
