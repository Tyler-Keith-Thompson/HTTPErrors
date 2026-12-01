// The README's examples, verbatim, so the README cannot drift from the code.

import Foundation
import HTTPErrors
import Testing

@Suite("README examples")
struct READMEExamplesTests {
    @Test("Usage: a 404 is matched by its constant, and another 4xx is rethrown as any HTTPError")
    func usage() throws {
        func fetchUser(at url: URL, answeredWith status: HTTPResponse.Status) throws -> Data {
            // What a client throws when the server answers with a 4xx.
            throw try HTTPClientError(
                request: HTTPRequest(method: .get, url: url),
                response: HTTPResponse(status: status),
                data: Data(),
                url: url
            )
        }

        func user(at url: URL, answeredWith status: HTTPResponse.Status) throws -> Data? {
            do {
                return try fetchUser(at: url, answeredWith: status)
            } catch HTTPClientError.notFound {
                return nil
            } catch let error as any HTTPError {
                print(error)  // HTTPClientError(403, GET) for a 403
                throw error
            }
        }

        let url = try #require(URL(string: "https://example.com/users/42"))
        let expectedMissing: Data? = nil
        let expectedRethrown: HTTPClientError = .forbidden
        func forbiddenUser() throws -> Data? {
            try user(at: url, answeredWith: .forbidden)
        }

        let actual = try user(at: url, answeredWith: .notFound)

        #expect(actual == expectedMissing)
        #expect(throws: expectedRethrown, performing: forbiddenUser)
    }
}
