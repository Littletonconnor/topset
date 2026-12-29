import Store
import SwiftData
import SwiftUI
import Testing

/// The reader the whole-app tests stand on sees what they rely on it to see.
@MainActor
@Suite("Screen reading")
struct ScreenReadingTests {
    let container: ModelContainer

    init() throws { container = try TopsetStore.makeContainer(inMemory: true) }

    private struct Fetching: View {
        @Environment(\.modelContext) private var context
        var body: some View { Text(verbatim: "\((try? context.fetch(FetchDescriptor<Workout>()))?.count ?? -1)") }
    }

    private struct Restless: View {
        @State private var count = 0
        var body: some View {
            Text(verbatim: "\(count)").onChange(of: count, initial: true) { count += 1 }
        }
    }

    private struct Late: View {
        var delay = Duration.milliseconds(150)
        @State private var words = "Loading"
        var body: some View {
            Text(verbatim: words)
                .task {
                    try? await Task.sleep(for: delay)
                    words = "Here"
                }
                // A watch that never ends holds nothing up.
                .task { while !Task.isCancelled { try? await Task.sleep(for: .seconds(60)) } }
        }
    }

    private struct Page: View {
        @State private var count = 0
        @State private var isOpen = false
        @State private var text = ""
        var isHeld = false
        var body: some View {
            VStack {
                Text(verbatim: "count \(count)")
                Button("Add") { count += 1 }
                Button {
                    isOpen = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Open")
                Button {
                } label: {
                    Image(systemName: "minus")
                }
                TextField("Name", text: $text)
            }
            .sheet(isPresented: $isOpen) { Sheet(name: text).interactiveDismissDisabled(isHeld) }
        }
    }

    private struct Sheet: View {
        @Environment(\.dismiss) private var dismiss
        let name: String
        var body: some View {
            Text(verbatim: "hello \(name)")
            Button("Done") { dismiss() }
        }
    }

    private func tap(_ words: String, in reading: ScreenReading) async throws {
        try #require(reading.buttons.first { $0.words == words }).tap()
        await reading.settle()
    }

    @Test("a database read while drawing is counted against the view that made it")
    func reads() async {
        let reading = ScreenReading(Fetching().modelContainer(container))
        #expect(await reading.settle())
        #expect(reading.readsWhileDrawing == ["Fetching": 1])
        #expect(reading.words == ["0"])
    }

    @Test("rows that share an id are found")
    func twins() async {
        let reading = ScreenReading(ForEach(["a", "b", "a"], id: \.self) { Text(verbatim: $0) })
        await reading.settle()
        #expect(reading.twins.values.first == ["a"])
        #expect(reading.words == ["a", "b", "a"])
    }

    @Test("a page that loads late has loaded before the screen counts as settled")
    func waitsForWork() async {
        let reading = ScreenReading(Late())
        #expect(await reading.settle())
        #expect(reading.words == ["Here"])
        await reading.close()
    }

    @Test("a page that once took too long is waited for again")
    func forgivesSlowWork() async {
        let slow = ScreenReading(Late(delay: .milliseconds(1300)))
        #expect(await slow.settle())
        #expect(slow.words == ["Loading"])
        try? await Task.sleep(for: .milliseconds(600))
        await slow.close()
        let next = ScreenReading(Late())
        #expect(await next.settle())
        #expect(next.words == ["Here"])
        await next.close()
    }

    @Test("a view that changes itself each time it draws never settles")
    func restless() async {
        #expect(await ScreenReading(Restless()).settle() == false)
    }

    @Test("buttons act, keep state, and are named by their label")
    func buttons() async throws {
        let reading = ScreenReading(Page())
        #expect(await reading.settle())
        #expect(reading.buttons.map(\.words) == ["Add", "Open", ""])
        try await tap("Add", in: reading)
        try await tap("Add", in: reading)
        #expect(reading.words.contains("count 2"))
    }

    @Test("a sheet covers the page, takes what was typed, and closes by its button or a swipe")
    func sheet() async throws {
        let reading = ScreenReading(Page())
        await reading.settle()
        try #require(reading.fields.first).type("Sam")
        await reading.settle()
        try await tap("Open", in: reading)
        #expect(reading.words.contains("hello Sam"))
        #expect(reading.buttons.map(\.words) == ["Done", "Swipe down"])
        try await tap("Done", in: reading)
        #expect(!reading.words.contains("hello Sam"))

        let held = ScreenReading(Page(isHeld: true))
        await held.settle()
        try await tap("Open", in: held)
        #expect(held.buttons.map(\.words) == ["Done"])
    }
}
