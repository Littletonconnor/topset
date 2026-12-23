import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Check names: only the names that probably mean a catalog exercise, each
/// with its best guess filled in, and the names nothing is close to. Sure
/// matches never show. Answers are saved per app, so the next file asks nothing.
struct ImportNamesScreen: View {
    let source: HistoryFile.Source
    let checks: [HistoryImporter.NameCheck]
    let newExercises: [String]
    let matched: Int
    let workouts: Int
    @Binding var resolutions: [String: String]
    let importing: Bool
    let onImport: () -> Void

    @Environment(\.modelContext) private var context
    @State private var picking: String?

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    checks.lazy.compactMap { $0.guess?.id }.first ?? "barbell-row", title: Text("Same lift, one name"),
                    detail: Text("So each lift keeps all its history."), size: .strip))
            if !checks.isEmpty {
                Section {
                    ForEach(checks) { check in
                        row(check.name, chosen: chosen(check.name, guess: check.guess), action: "Change")
                    }
                } header: {
                    SectionLabel("Best guesses")
                } footer: {
                    Text("The other \(matched) names matched for sure.")
                }
            }
            if !newExercises.isEmpty {
                Section {
                    ForEach(newExercises, id: \.self) { name in
                        row(name, chosen: chosen(name, guess: nil), action: "Pick one")
                    }
                } header: {
                    SectionLabel("New to Topset")
                } footer: {
                    Text("Your answers carry over to the next \(source.title) import.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Check names")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton("Import \(workouts) workouts", action: onImport).working(importing)
                Text("Undo any time in You › Your data › Import history.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .sheet(item: Binding(get: { picking.map { PickedName(name: $0) } }, set: { picking = $0?.name })) { picked in
            ImportPickSheet(
                name: picked.name, source: source,
                candidates: HistoryImporter(context: context).candidates(for: picked.name),
                all: HistoryImporter(context: context).exercises,
                selected: resolutions[picked.name]
            ) { answer in
                resolutions[picked.name] = answer
            }
            .presentationDetents([.medium, .large])
        }
    }

    /// The exercise a name will import as: the lifter's answer, else the guess.
    /// Nil means a new exercise of the lifter's own.
    private func chosen(_ name: String, guess: CatalogExercise?) -> CatalogExercise? {
        guard let answer = resolutions[name] else { return guess }
        return answer == ImportAnswers.ownExercise ? nil : Catalog.exercise(answer) ?? guess
    }

    private func row(_ name: String, chosen: CatalogExercise?, action: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: "“\(name)”").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            HStack(spacing: Space.s3) {
                if let chosen {
                    ExerciseIcon(chosen.id, size: 36)
                } else {
                    Image(systemName: "plus").frame(width: 36, height: 36).foregroundStyle(Palette.ink2)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: chosen?.name ?? String(localized: "Your own exercise"))
                        .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if chosen == nil {
                        Text("Nothing in the catalog is close").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Spacer()
                Button(action) { picking = name }
                    .buttonStyle(.pill)
            }
        }
        .padding(.vertical, 2)
    }
}

/// The name whose "Which exercise?" sheet is open.
private struct PickedName: Identifiable {
    let name: String
    var id: String { name }
}
