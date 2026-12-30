import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// How heavy and how long: a HIIT workout's move under the open sky with its weight beside it, and two wheels to
/// spin. The note under its name is a tap away.
struct MoveWheelsScreen: View {
    private let pick: MovePick
    private let wheels: MoveWheels
    private let exercise: CatalogExercise?
    private let onDone: (HIITMove) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @State private var move: HIITMove
    /// Where each wheel was left, so Time and back keeps the time.
    @State private var seconds: Int
    @State private var reps: Int
    @State private var gym: GymInput = .standard
    @State private var isNoting = false

    /// Under the sky: the wheels with the control over them.
    private static let panel: CGFloat = 300
    private static let leastSky: CGFloat = 250
    private static let usualReps = 12

    init(_ pick: MovePick, onDone: @escaping (HIITMove) -> Void) {
        let exercise = pick.exercise
        let wheels = MoveWheels(exercise, move: pick.move)
        let move = wheels.fitted(pick.move)
        self.pick = pick
        self.exercise = exercise
        self.wheels = wheels
        self.onDone = onDone
        _move = State(initialValue: move)
        _seconds = State(initialValue: move.amount.seconds ?? HIITMove.usualAmount.seconds ?? 40)
        _reps = State(initialValue: move.amount.reps ?? Self.usualReps)
    }

    var body: some View {
        GeometryReader { proxy in
            SkyPage(title: move.name, light: light) { place in
                sky(place, height: max(Self.leastSky, proxy.size.height - Self.panel) + place.top)
            } rest: {
                if !wheels.reps.isEmpty { amountKind }
                HStack(spacing: 0) {
                    if !wheels.loadsLb.isEmpty { loadWheel }
                    amountWheel
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(pick.isEdit ? "Save" : "Add") { onDone(pick.ready(move, in: context)) }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .sheet(isPresented: $isNoting) {
            NoteSheet(
                initial: move.note ?? "", exerciseID: pick.drawing,
                prompt: String(localized: "What should you remember?")
            ) { text, _ in
                move.note = text.isEmpty ? nil : text
            }
        }
        .onAppear { gym = WorkoutLog(context: context).gym }
    }

    private var light: TrailLight { TrailLight(at: skyTime ?? .now) }

    // MARK: The sky

    private func sky(_ place: SkyPlace, height: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            LiftScene(pick.drawing, light: light, across: 0.27, share: 0.5, clear: SkyPlace.tuck, title: place.top)
                .overlay(alignment: .bottomTrailing) { gear(width: place.width) }
                .padding(.horizontal, -place.margin)
            VStack(alignment: .leading, spacing: Space.s1) {
                SkyWords(title: move.name)
                Button {
                    isNoting = true
                } label: {
                    HStack(spacing: Space.s2) {
                        Text(verbatim: move.note ?? String(localized: "Add a note"))
                            .multilineTextAlignment(.leading)
                            .maxLines(2)
                        Image(systemName: "pencil")
                    }
                    .font(.topsetBody)
                    .frame(minHeight: HitTarget.min, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .onSky(light)
            .padding(.top, place.top)
            .padding(.horizontal, Space.s5)
        }
        .frame(height: height)
    }

    /// The weight on the ground beside the lifter, once there is one.
    @ViewBuilder
    private func gear(width: CGFloat) -> some View {
        if move.loadLb != nil || LiftLoad.empty(exercise) != .lifter {
            LoadGear(exercise, loadLb: move.loadLb, gym: gym)
                .frame(width: width * 0.48, height: 132)
                .padding(.bottom, SkyPlace.tuck + Space.s2)
        }
    }

    // MARK: The wheels

    private var amountKind: some View {
        Picker("Count it in", selection: isTimed) {
            Text("Time").tag(true)
            Text("Reps").tag(false)
        }
        .pickerStyle(.segmented)
    }

    private var isTimed: Binding<Bool> {
        Binding(get: { move.amount.seconds != nil }, set: { move.amount = $0 ? .seconds(seconds) : .reps(reps) })
    }

    private var loadWheel: some View {
        Picker("Weight", selection: $move.loadLb) {
            Text("No weight").tag(Double?.none)
            ForEach(wheels.loadsLb, id: \.self) { load in
                Text(verbatim: loadLabel(load)).tag(Double?.some(load))
            }
        }
        .pickerStyle(.wheel)
    }

    @ViewBuilder private var amountWheel: some View {
        if isTimed.wrappedValue {
            Picker("Time", selection: $seconds) {
                ForEach(wheels.seconds, id: \.self) { Text(verbatim: HIITMove.Amount.seconds($0).text).tag($0) }
            }
            .pickerStyle(.wheel)
            .onChange(of: seconds) { move.amount = .seconds(seconds) }
        } else {
            Picker("Reps", selection: $reps) {
                ForEach(wheels.reps, id: \.self) { Text(verbatim: HIITMove.Amount.reps($0).text).tag($0) }
            }
            .pickerStyle(.wheel)
            .onChange(of: reps) { move.amount = .reps(reps) }
        }
    }
}
