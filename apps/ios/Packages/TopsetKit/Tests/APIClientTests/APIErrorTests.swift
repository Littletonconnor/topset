import Testing

@testable import APIClient

@Suite("API errors")
struct APIErrorTests {
    @Test("statuses sort into what the outbox should do")
    func statuses() {
        #expect(APIError(status: 401, message: nil) == .unauthorized)
        #expect(APIError(status: 429, message: nil).isRetryable)
        #expect(APIError(status: 502, message: nil).isRetryable)
        #expect(!APIError(status: 422, message: "no").isRetryable)
    }
}
