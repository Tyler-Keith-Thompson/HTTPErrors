// The README's examples, verbatim, so the README cannot drift from the code.

import Foundation
import HTTPErrors
import Testing

@Suite("README examples")
struct READMEExamplesTests {
    @Test("Usage")
    func usage() {
        struct RateLimited: HTTPError {
            var status: HTTPResponse.Status { .tooManyRequests }
            var request: HTTPRequest? { nil }
            var response: HTTPResponse? { nil }
            var data: Data? { nil }
            var url: URL? { nil }
        }

        func send() throws {
            throw RateLimited()
        }

        let expected: String = "RateLimited(429)"

        do {
            try send()
        } catch let error as any HTTPError {
            #expect("\(error)" == expected)
        } catch {
            Issue.record("caught \(error) as something other than an HTTPError")
        }
    }
}
