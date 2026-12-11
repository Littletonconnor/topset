/// Why a request failed, sorted by what the outbox should do about it.
public enum APIError: Error, Equatable, Sendable {
    /// No sign-in, or the token expired. Keep the change and ask for sign-in.
    case unauthorized
    /// The server refused this change for good (a 4xx other than 401 and 429).
    /// Retrying sends the same bytes and gets the same answer.
    case rejected(status: Int, message: String?)
    /// Worth retrying later: a 5xx, a 429, or no network.
    case unavailable(status: Int?)
    /// The response wasn't HTTP at all.
    case notHTTP

    /// True when the same request may succeed later.
    public var isRetryable: Bool {
        switch self {
        case .unavailable, .notHTTP: true
        case .unauthorized, .rejected: false
        }
    }

    init(status: Int, message: String?) {
        switch status {
        case 401: self = .unauthorized
        case 429, 500...599: self = .unavailable(status: status)
        default: self = .rejected(status: status, message: message)
        }
    }
}
