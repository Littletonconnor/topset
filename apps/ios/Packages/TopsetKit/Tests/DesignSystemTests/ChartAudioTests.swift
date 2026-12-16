import Accessibility
import Foundation
import Testing

@testable import DesignSystem

@Suite("Chart audio")
struct ChartAudioTests {
    @Test("values read with one decimal at most and their unit")
    func spoken() {
        #expect(ChartAudio.spoken(185, unit: "lb") == "185 lb")
        #expect(ChartAudio.spoken(12.25, unit: "sets").hasPrefix("12."))
        #expect(ChartAudio.spoken(7, unit: "") == "7")
    }

    @Test("one point, or none, still makes a range the graph can play")
    func span() {
        #expect(ChartAudio.span([]) == 0...1)
        #expect(ChartAudio.span([185]) == 185...186)
        #expect(ChartAudio.span([180, 200, 190]) == 180...200)
    }

    @Test("every point becomes one data point in one series")
    func descriptor() {
        let day = Date(timeIntervalSinceReferenceDate: 0)
        let audio = ChartAudio(
            title: "Estimated max", measure: "Weight", unit: "lb",
            points: [.init(date: day, value: 200), .init(date: day.addingTimeInterval(86_400), value: 205)])
        let chart = audio.makeChartDescriptor()
        #expect(chart.title == "Estimated max")
        #expect(chart.series.first?.dataPoints.count == 2)
    }

    @Test("a caller's words read each value, as the screen shows it")
    func callerWords() {
        let audio = ChartAudio(
            title: "Body weight", measure: "Weight", points: [.init(date: .now, value: 97.5)]
        ) { _ in "97.5 kg" }
        #expect(audio.spoken(97.5) == "97.5 kg")
    }
}
