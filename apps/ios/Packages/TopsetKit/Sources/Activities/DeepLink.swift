import Foundation

/// Where a tap on a widget, the Live Activity or a notification opens the
/// app: topset:// URLs that the widgets and notifications write and
/// `AppFeature` reads, and the https app links an AI's chat hands out
/// (https://mcp.gettopset.app/open/proposals/<id>), which name the same screens.
public nonisolated enum DeepLink: Hashable, Sendable {
    /// The running workout, or Home when none runs.
    case workout
    /// The run or walk being tracked.
    case run
    /// An exercise's history and chart, by catalog id.
    case exercise(String)
    /// An AI's draft, on its review screen.
    case proposal(String)
    /// Program › Reports.
    case reports
    /// "Add Sam as a friend?", by the code in a friend link.
    case friend(String)
    /// A friend's program to read and start, by the code in its link.
    case sharedProgram(String)
    /// "Ask Sam to be friends?", by the code in the link of a workout Sam sent.
    case sharedWorkout(String)
    /// A challenge's result page, by the result's id.
    case challengeResult(String)

    public static let scheme = "topset"
    /// The host whose /open/, /f/ and /p/ links the app claims. A /w/ link opens in Safari, and reaches the app
    /// from its page or pasted on Welcome.
    public static let appLinkHost = "mcp.gettopset.app"

    /// The URL to hand WidgetKit; nil only for an id that is not a valid path.
    public var url: URL? {
        var components = URLComponents()
        components.scheme = Self.scheme
        switch self {
        case .workout: components.host = "workout"
        case .run: components.host = "run"
        case .exercise(let id):
            components.host = "exercise"
            components.path = "/\(id)"
        case .proposal(let id):
            components.host = "proposals"
            components.path = "/\(id)"
        case .reports: components.host = "reports"
        case .friend(let code):
            components.host = "friends"
            components.path = "/\(code)"
        case .sharedProgram(let code):
            components.host = "p"
            components.path = "/\(code)"
        case .sharedWorkout(let code):
            components.host = "w"
            components.path = "/\(code)"
        case .challengeResult(let id):
            components.host = "results"
            components.path = "/\(id)"
        }
        return components.url
    }

    /// The link a URL names, or nil for anything else.
    public init?(url: URL) {
        let host: String?
        let id: String?
        let parts = url.pathComponents.dropFirst()
        if url.scheme == Self.scheme {
            host = url.host()
            id = parts.first
        } else if url.scheme == "https", url.host() == Self.appLinkHost, let page = parts.first {
            // /open/proposals/<id> names its screen second; /f/, /p/ and /w/<code> name it first.
            host = page == "open" ? parts.dropFirst().first : ["f": "friends", "p": "p", "w": "w"][page]
            id = parts.dropFirst(page == "open" ? 2 : 1).first
        } else {
            return nil
        }
        switch host {
        case "workout": self = .workout
        case "run": self = .run
        case "exercise":
            guard let id, !id.isEmpty else { return nil }
            self = .exercise(id)
        case "proposals":
            guard let id, !id.isEmpty else { return nil }
            self = .proposal(id)
        case "reports": self = .reports
        case "friends":
            guard let id, !id.isEmpty else { return nil }
            self = .friend(id)
        case "p":
            guard let id, !id.isEmpty else { return nil }
            self = .sharedProgram(id)
        case "w":
            guard let id, !id.isEmpty else { return nil }
            self = .sharedWorkout(id)
        case "results":
            guard let id, !id.isEmpty else { return nil }
            self = .challengeResult(id)
        default: return nil
        }
    }
}
