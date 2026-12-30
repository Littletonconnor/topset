/// Reads a screen the way SwiftUI would draw it, with no pixels: it asks every view for its `body`, keeps `@State`
/// between draws, passes the environment down, runs `onAppear`, `task` and `onChange`, and follows sheets and pushed
/// pages. Tests ask it which words and buttons are on the screen and what drawing them cost. Nothing of Apple's is
/// like it: a test that uses it runs on Linux alone.
@MainActor public final class ScreenReading {
    public struct Tappable {
        public let words: String
        public let isEnabled: Bool
        /// The app's view that has it.
        public let view: String
        let action: () -> Void
        @MainActor public func tap() { action() }
    }

    public struct Field {
        public let words: String
        public let isEnabled: Bool
        let write: (String) -> Void
        @MainActor public func type(_ text: String) { write(text) }
    }

    /// Where a `NavigationLink` goes: a view, or a value that a `navigationDestination` around it opens.
    public enum Page {
        case view(any View)
        case value(Any?)
    }

    /// Every piece of text on the screen, in order, spoken labels included.
    public private(set) var words: [String] = []
    public private(set) var buttons: [Tappable] = []
    public private(set) var fields: [Field] = []
    /// What takes a tap without being a button, which VoiceOver can't press.
    public private(set) var taps: [Tappable] = []
    /// Database reads made while a view drew, and the view that made them.
    public private(set) var readsWhileDrawing: [String: Int] = [:]
    /// Ids two rows of one list share, by the view that has them: SwiftUI draws the first row twice.
    public private(set) var twins: [String: Set<AnyHashable>] = [:]
    /// How often the screen drew before nothing changed any more.
    public private(set) var draws = 0
    /// The words the last draw changed.
    public private(set) var changed: [String] = []

    private let root: any View
    private var environment: EnvironmentValues
    private var pages: [ObjectIdentifier: (Any) -> (any View)?] = [:]
    private var kept: [String: [AnyObject]] = [:]
    private var watched: [String: Any] = [:]
    private var appeared: Set<String> = []
    private let work = ScreenWork()
    private var due: [() -> Void] = []
    /// The views whose `onChange`, `onAppear` or `task` ran after the last draw.
    public private(set) var acted: [String] = []
    /// The app's view being read.
    private var viewing = ""
    /// Inside a row of pages, before the pages themselves.
    private var isPaging = false
    /// Links tapped, whose pages are open.
    private var opened: Set<String> = []
    /// The sheet being read has typing in it that a swipe would lose.
    private var holds = false
    /// What the sheet or question in front offers: it covers the rest of the screen's buttons.
    private var front: (buttons: [Tappable], fields: [Field])?

    public init(_ root: some View, environment: EnvironmentValues = EnvironmentValues()) {
        self.root = root
        self.environment = environment
    }

    /// Draws, lets what appeared do its work, and draws again until that work is done and the screen stays the same.
    /// - Returns: false when it was still changing after `limit` draws.
    @discardableResult public func settle(limit: Int = 12) async -> Bool {
        var last: [String]?
        var changes = 0
        while changes < limit {
            draw()
            let now = due
            due = []
            if now.isEmpty, last == words {
                if await work.finishesSome() { continue }
                // Work that never ends may still have changed the screen before it was given up on.
                draw()
                if due.isEmpty, last == words { return true }
                continue
            }
            changes += 1
            changed = words.difference(from: last ?? []).insertions.map {
                switch $0 {
                case .insert(_, let word, _), .remove(_, let word, _): word
                }
            }
            last = words
            for action in now { action() }
            for _ in 0..<3 { try? await Task.sleep(for: .milliseconds(2)) }
        }
        return false
    }

    /// Ends the work the screen started, as leaving it does.
    public func close() async {
        work.cancel { _ in true }
        for _ in 0..<5 { await Task.yield() }
    }

    public func draw() {
        words = []
        buttons = []
        fields = []
        taps = []
        pages = [:]
        readsWhileDrawing = [:]
        twins = [:]
        draws += 1
        front = nil
        acted = []
        read([root], at: "")
        if let front { (buttons, fields) = front }
    }

    // MARK: Reading

    func read(_ views: [any View], at place: String) {
        for (index, view) in views.enumerated() {
            if let view = view as? any PrimitiveView {
                view.read(by: self, at: "\(place).\(index)")
            } else {
                read(own: view, at: "\(place).\(index)")
            }
        }
    }

    /// A view of the app's: its body, with the state it kept from the last draw.
    private func read<V: View>(own view: V, at place: String) {
        guard V.Body.self != Never.self else { return }
        let place = "\(place)\(V.self)"
        prepare(view, at: place)
        let outer = viewing
        viewing = "\(V.self)"
        read([counted(by: viewing) { view.body }], at: place)
        viewing = outer
    }

    func read<M: ViewModifier>(_ content: any View, in modifier: M, at place: String) {
        let place = "\(place)\(M.self)"
        prepare(modifier, at: place)
        read(
            [counted(by: "\(M.self)") { modifier.body(content: _ViewModifier_Content(parts: [content])) }], at: place)
    }

    func read(toolbar item: any ToolbarContent, at place: String) {
        func open<T: ToolbarContent>(_ item: T) {
            if let item = item as? any PrimitiveView { return item.read(by: self, at: place) }
            if let item = item as? any PrimitiveToolbarContent { return read(item.parts, at: place) }
            prepare(item, at: "\(place)\(T.self)")
            read(toolbar: item.body, at: "\(place)\(T.self)")
        }
        open(item)
    }

    private func counted<Drawn>(by name: String, _ body: () -> Drawn) -> Drawn {
        let work = DrawingWork()
        let drawn = DrawingWork.$current.withValue(work) { body() }
        if work.reads > 0 { readsWhileDrawing[name, default: 0] += work.reads }
        return drawn
    }

    /// Gives a view its environment and the state it kept.
    private func prepare(_ view: Any, at place: String) {
        var mine: [AnyObject] = []
        let before = kept[place]
        for property in Mirror(reflecting: view).children {
            (property.value as? any ReadsEnvironment)?.take(environment)
            guard let state = property.value as? any KeepsState else { continue }
            if let before, mine.count < before.count { state.keep(before[mine.count]) }
            mine.append(state.box)
        }
        if !mine.isEmpty { kept[place] = mine }
    }

    // MARK: What a view says it has

    func saw(_ text: String) {
        if !text.isEmpty { words.append(text) }
    }

    /// Pages side by side, of which the phone draws the one it is on and little more.
    func read(pages parts: [any View], at place: String) {
        let outer = isPaging
        isPaging = true
        read(parts, at: place)
        isPaging = outer
    }

    /// A list's rows, or of pages the first, the last and the middle one, where a calendar opens.
    func onScreen<Row>(_ rows: [Row]) -> [Row] {
        guard isPaging, rows.count > 3 else { return rows }
        isPaging = false
        return [rows[0], rows[rows.count / 2], rows[rows.count - 1]]
    }

    func saw(twin id: AnyHashable) { twins[viewing, default: []].insert(id) }

    func saw(button parts: [any View], _ action: @escaping () -> Void, at place: String) {
        let first = words.count
        read(parts, at: place)
        buttons.append(
            Tappable(
                words: words[first...].joined(separator: " "), isEnabled: environment.isEnabled, view: viewing,
                action: action))
    }

    func saw(field parts: [any View], _ write: @escaping (String) -> Void, at place: String) {
        let first = words.count
        read(parts, at: place)
        fields.append(
            Field(words: words[first...].joined(separator: " "), isEnabled: environment.isEnabled, write: write))
    }

    func saw(link parts: [any View], to page: Page, at place: String) {
        saw(button: parts, { [weak self] in self?.opened.insert(place) }, at: place)
        guard opened.contains(place) else { return }
        let view: (any View)? =
            switch page {
            case .view(let view): view
            case .value(let value): value.flatMap { pages[ObjectIdentifier(type(of: $0))]?($0) }
            }
        guard let view else { return }
        read(view, closedBy: { [weak self] in self?.opened.remove(place) }, at: "\(place)/page")
        buttons.append(
            Tappable(words: "Back", isEnabled: true, view: viewing) { [weak self] in self?.opened.remove(place) })
    }

    /// Reads what covers the screen. One opened from it covers it in turn.
    private func inFront(_ read: () -> Void) {
        let behind = (buttons, fields)
        let before = front
        (buttons, fields, front) = ([], [], nil)
        read()
        front = front ?? (buttons.isEmpty && fields.isEmpty ? before : (buttons, fields))
        (buttons, fields) = behind
    }

    /// Reads a page or sheet, whose `dismiss` is `close`.
    private func read(_ page: any View, closedBy close: @escaping () -> Void, at place: String) {
        let outer = environment
        environment.dismiss.close = close
        environment.isEnabled = true
        read([page], at: place)
        environment = outer
    }

    // MARK: Modifiers

    /// What a modifier does beyond how the view looks.
    public enum Effect {
        case sets((inout EnvironmentValues) -> Void)
        case shows(() -> Void, () -> (any View)?)
        case holds(Bool)
        case asks(Binding<Bool>, [any View])
        case labels([any View])
        case taps(() -> Void)
        case opens(ObjectIdentifier, (Any) -> (any View)?)
        case appears(() -> Void)
        case starts(id: Any?, isSame: (Any) -> Bool, @isolated(any) () async -> Void)
        case watches(Any, isInitial: Bool, isSame: (Any) -> Bool, (Any) -> Void)
    }

    func read(_ content: any View, having effect: Effect, at place: String) {
        switch effect {
        case .sets(let change):
            let outer = environment
            change(&environment)
            read([content], at: place)
            environment = outer
        case .shows(let close, let page):
            read([content], at: place)
            guard let page = page() else { return forget("\(place).shown") }
            let outer = holds
            holds = false
            inFront {
                read(page, closedBy: close, at: "\(place).shown")
                if !holds {
                    buttons.append(Tappable(words: "Swipe down", isEnabled: true, view: viewing, action: close))
                }
            }
            holds = outer
        case .holds(let isHeld):
            read([content], at: place)
            holds = holds || isHeld
        case .asks(let isAsking, let parts):
            read([content], at: place)
            guard isAsking.wrappedValue else { return }
            inFront {
                read(parts, at: "\(place).asked")
                // Any answer closes the question.
                buttons = buttons.map { button in
                    Tappable(words: button.words, isEnabled: button.isEnabled, view: button.view) {
                        isAsking.wrappedValue = false
                        button.action()
                    }
                }
            }
        case .labels(let label):
            let first = buttons.count
            read([content], at: place)
            let said = words.count
            read(label, at: "\(place).label")
            // The label is what the control inside is called.
            for index in buttons.indices[first...] where buttons[index].words.isEmpty {
                let button = buttons[index]
                buttons[index] = Tappable(
                    words: words[said...].joined(separator: " "), isEnabled: button.isEnabled,
                    view: button.view, action: button.action)
            }
        case .taps(let action):
            let first = words.count
            read([content], at: place)
            taps.append(
                Tappable(
                    words: words[first...].joined(separator: " "), isEnabled: true, view: viewing, action: action))
        case .opens(let type, let page):
            pages[type] = page
            read([content], at: place)
        case .appears(let action):
            read([content], at: place)
            if appeared.insert(place).inserted {
                due.append(action)
                acted.append(viewing)
            }
        case .starts(let id, let isSame, let action):
            read([content], at: place)
            let before = watched.updateValue(id as Any, forKey: place)
            guard before.map({ !isSame($0) }) ?? true else { return }
            acted.append(viewing)
            work.cancel { $0 == place }
            due.append { [weak self] in self?.work.start(at: place, action) }
        case .watches(let value, let isInitial, let isSame, let action):
            read([content], at: place)
            let before = watched.updateValue(value, forKey: place)
            if let before {
                if !isSame(before) {
                    due.append { action(before) }
                    acted.append(viewing)
                }
            } else if isInitial {
                due.append { action(value) }
            }
        }
    }

    func read(
        _ root: any View, pushing path: [AnyHashable], back: @escaping (Int) -> Void, at place: String
    ) {
        read([root], at: place)
        for (index, element) in path.enumerated() {
            let value = element.base
            guard let page = pages[ObjectIdentifier(type(of: value))]?(value) else { continue }
            read(page, closedBy: { back(index) }, at: "\(place)/page\(index)")
            buttons.append(Tappable(words: "Back", isEnabled: true, view: viewing) { back(index) })
        }
        // A page gone back from is gone, as on a phone: the next one pushed starts afresh.
        forget("\(place)/page\(path.count)")
    }

    /// What was under `place` left the screen: opened again, it starts afresh.
    private func forget(_ place: String) {
        guard kept.keys.contains(where: { $0.hasPrefix(place) }) || appeared.contains(where: { $0.hasPrefix(place) })
        else { return }
        kept = kept.filter { !$0.key.hasPrefix(place) }
        watched = watched.filter { !$0.key.hasPrefix(place) }
        appeared = appeared.filter { !$0.hasPrefix(place) }
        opened = opened.filter { !$0.hasPrefix(place) }
        work.cancel { $0.hasPrefix(place) }
    }
}

/// Work the app does while SwiftUI draws, counted by the stand-in that does it.
public final class DrawingWork: @unchecked Sendable {
    /// Set while a view's `body` runs, for that body alone: work elsewhere at the same time isn't its own.
    @TaskLocal public static var current: DrawingWork?
    /// Database reads. Only the body being drawn counts them, so one thread writes this.
    public var reads = 0
}

/// A property wrapper whose value outlives the view.
protocol KeepsState {
    var box: AnyObject { get }
    func keep(_ box: AnyObject)
}

/// A property wrapper that reads what the views around it set.
public protocol ReadsEnvironment {
    @MainActor func take(_ values: EnvironmentValues)
}
