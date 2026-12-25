import SwiftUI
import Training
import WatchSync

/// How it went, until Done.
struct SummaryScreen: View {
    let model: WristModel
    let summary: WristLog.Summary

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    Text(summary.name).font(.title2.bold())
                    Text("\(lengthText(summary.seconds)) · \(summary.sets == 1 ? "1 set" : "\(summary.sets) sets")")
                    ForEach(summary.bests, id: \.self) { name in
                        Label("New best: \(name)", systemImage: "trophy.fill").foregroundStyle(.yellow)
                    }
                    if let bpm = model.heart.averageBpm {
                        Label("\(bpm) bpm average", systemImage: "heart.fill")
                    }
                    if let calories = model.heart.calories {
                        Label("\(calories) cal", systemImage: "flame.fill")
                    }
                    if model.heart.isSaved {
                        Text("Saved to Apple Health").font(.footnote).foregroundStyle(.secondary)
                    }
                    Button("Done") { model.closeSummary() }
                        .buttonStyle(.borderedProminent)
                        .handGestureShortcut(.primaryAction)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle("Finished")
        }
    }
}
