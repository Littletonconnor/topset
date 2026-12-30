import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The three things a level compares, asked for right on a lift's rack:
/// saved to the profile, so nobody has to go and find them in You.
struct StrengthDetailsSheet: View {
    let details: LifterDetails
    let onSaved: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var sex: String?
    @State private var weight = ""
    @State private var birthYear: Int?
    @FocusState private var typing: Bool

    init(details: LifterDetails, onSaved: @escaping () -> Void) {
        self.details = details
        self.onSaved = onSaved
        _sex = State(initialValue: details.sex)
        _weight = State(initialValue: Self.shown(details.bodyweightLb))
        _birthYear = State(initialValue: details.birthYear)
    }

    var body: some View {
        NavigationStack {
            Form {
                fields
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Your details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        save()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(sex == nil || typed == nil)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(isChanged)
    }

    private var isChanged: Bool {
        sex != details.sex || birthYear != details.birthYear || weight != Self.shown(details.bodyweightLb)
    }

    private var fields: some View {
        Section {
            Picker("Sex", selection: $sex) {
                if sex == nil { Text("Choose").tag(String?.none) }
                Text("Female").tag(String?.some("female"))
                Text("Male").tag(String?.some("male"))
                Text("Other").tag(String?.some("other"))
            }
            .tint(Palette.ink2)
            LabeledContent("Body weight") {
                HStack(spacing: Space.s1) {
                    TextField("Body weight", text: $weight, prompt: Text(verbatim: "0"))
                        .keyboardType(.decimalPad)
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .focused($typing)
                    Text(verbatim: BodyText.symbol(.bodyweightLb)).foregroundStyle(Palette.ink2)
                }
            }
            Picker("Born", selection: $birthYear) {
                Text("Not set").tag(Int?.none)
                ForEach(Self.birthYears(details.year), id: \.self) {
                    Text(verbatim: "\($0)").tag(Int?.some($0))
                }
            }
            .tint(Palette.ink2)
        } footer: {
            Text(footer)
        }
    }

    private var footer: LocalizedStringKey {
        sex == "other"
            ? "Levels compare you with women or with men. With Other, each lift shows how much stronger you got."
            : "Saved to your profile. Friends see your level, never these."
    }

    private var typed: Double? { BodyText.typed(.bodyweightLb, weight) }

    /// Ages 13 to 90, newest first.
    static func birthYears(_ year: Int) -> [Int] { Array(stride(from: year - 13, through: year - 90, by: -1)) }

    private static func shown(_ pounds: Double?) -> String {
        pounds.map { BodyText.number(.bodyweightLb, $0) } ?? ""
    }

    private func save() {
        let profile = Profile(context: context)
        if let athlete = profile.current() {
            athlete.sex = sex
            athlete.birthYear = birthYear
            profile.save()
        }
        // A weight left as it was isn't a new weigh-in.
        if let typed, weight != Self.shown(details.bodyweightLb) {
            BodyLog(context: context).record(.bodyweightLb, value: typed)
        }
        dismiss()
        onSaved()
    }
}
